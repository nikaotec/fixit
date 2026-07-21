import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class OfflineUploadTask {
  final String localPath;
  final String storagePath;
  final String firestoreDocPath;
  final String firestoreField;
  final Map<String, dynamic>? additionalData;

  OfflineUploadTask({
    required this.localPath,
    required this.storagePath,
    required this.firestoreDocPath,
    required this.firestoreField,
    this.additionalData,
  });

  Map<String, dynamic> toMap() {
    return {
      'localPath': localPath,
      'storagePath': storagePath,
      'firestoreDocPath': firestoreDocPath,
      'firestoreField': firestoreField,
      if (additionalData != null) 'additionalData': additionalData,
    };
  }

  factory OfflineUploadTask.fromMap(Map<String, dynamic> map) {
    return OfflineUploadTask(
      localPath: map['localPath'] ?? '',
      storagePath: map['storagePath'] ?? '',
      firestoreDocPath: map['firestoreDocPath'] ?? '',
      firestoreField: map['firestoreField'] ?? '',
      additionalData: map['additionalData'] != null
          ? Map<String, dynamic>.from(map['additionalData'])
          : null,
    );
  }
}

class OfflineSyncManager {
  static const String _prefsKey = 'offline_upload_queue';
  static final List<OfflineUploadTask> _queue = [];
  static bool _isProcessing = false;
  static Timer? _syncTimer;

  static List<OfflineUploadTask> get queue => List.unmodifiable(_queue);

  /// Inicializa o gerenciador, carrega a fila persistente e inicia o loop de sincronização
  static Future<void> initialize() async {
    await _loadQueue();
    print('ℹ️ OfflineSyncManager inicializado com ${_queue.length} tarefas na fila.');

    // Agenda verificação periódica de conectividade a cada 30 segundos
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_queue.isNotEmpty && !_isProcessing) {
        processQueue();
      }
    });

    // Dispara uma tentativa imediata caso já haja tarefas na inicialização
    if (_queue.isNotEmpty) {
      processQueue();
    }
  }

  /// Adiciona uma nova tarefa de upload na fila local e salva no SharedPreferences
  static Future<void> enqueueUpload({
    required String localPath,
    required String storagePath,
    required String firestoreDocPath,
    required String firestoreField,
    Map<String, dynamic>? additionalData,
  }) async {
    final task = OfflineUploadTask(
      localPath: localPath,
      storagePath: storagePath,
      firestoreDocPath: firestoreDocPath,
      firestoreField: firestoreField,
      additionalData: additionalData,
    );

    _queue.add(task);
    await _saveQueue();
    print('📥 Nova tarefa offline adicionada à fila: ${task.storagePath}');

    // Tenta processar imediatamente se não estiver rodando
    if (!_isProcessing) {
      processQueue();
    }
  }

  /// Processa todas as tarefas da fila se houver internet ativa
  static Future<void> processQueue() async {
    if (_isProcessing || _queue.isEmpty) return;

    // Verifica conectividade real enviando um ping leve para google.com
    final hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      print('🌐 Sem conectividade real com a internet. Sincronização offline aguardando...');
      return;
    }

    _isProcessing = true;
    print('🔄 Iniciando processamento da fila de sincronização offline (${_queue.length} pendentes)...');

    final List<OfflineUploadTask> completedTasks = [];

    for (final task in List<OfflineUploadTask>.from(_queue)) {
      final file = File(task.localPath);
      try {
        if (!await file.exists()) {
          print('⚠️ Arquivo local não encontrado: ${task.localPath}. Removendo da fila.');
          completedTasks.add(task);
          continue;
        }

        print('📤 Enviando arquivo offline para o Storage: ${task.storagePath}');
        final ref = FirebaseStorage.instance.ref(task.storagePath);
        final uploadTask = ref.putFile(file);
        final snapshot = await uploadTask;

        if (snapshot.state == TaskState.success) {
          final downloadUrl = await ref.getDownloadURL();
          print('✅ Arquivo offline enviado com sucesso! URL obtida: $downloadUrl');

          // Atualiza a informação correspondente no Firestore
          await _updateFirestore(task, downloadUrl);

          // Apaga o arquivo temporário local do dispositivo
          await file.delete();

          completedTasks.add(task);
        } else {
          print('❌ Sincronização falhou para tarefa: ${task.storagePath} (Status: ${snapshot.state})');
        }
      } catch (e) {
        print('❌ Erro ao processar tarefa offline (${task.storagePath}): $e');
        
        final errorMsg = e.toString();
        final isNetworkError = e is SocketException ||
                               errorMsg.contains('SocketException') ||
                               errorMsg.contains('network_error') ||
                               errorMsg.contains('Connection failed') ||
                               errorMsg.contains('Connection timed out');

        if (isNetworkError) {
          print('🌐 Conexão de rede local indisponível durante a sincronização. Pausando fila.');
          break;
        }

        // Para qualquer outro erro (com internet ativa, ex: billing/402, quota, regras), convertemos para Base64
        print('⚠️ Falha de processamento no Storage. Convertendo arquivo local em Base64 como fallback definitivo.');
        try {
          final fileBytes = await file.readAsBytes();
          final base64Image = base64Encode(fileBytes);
          final mimeType = task.additionalData?['mimeType'] ?? 'image/png';
          final dataUri = 'data:$mimeType;base64,$base64Image';
          
          await _updateFirestore(task, dataUri);
          await file.delete();
          completedTasks.add(task);
          continue;
        } catch (readErr) {
          print('❌ Erro ao converter arquivo local para Base64: $readErr');
        }
      }
    }

    // Remove as tarefas concluídas e salva o novo estado da fila
    if (completedTasks.isNotEmpty) {
      _queue.removeWhere((t) => completedTasks.contains(t));
      await _saveQueue();
      print('💾 Fila salva. ${_queue.length} tarefas restantes.');
    }

    _isProcessing = false;
  }

  /// Pinga google.com para testar conectividade real de internet
  static Future<bool> _checkInternetConnection() async {
    try {
      final response = await http.get(Uri.parse('https://www.google.com')).timeout(
            const Duration(seconds: 3),
          );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Aplica a URL da mídia de forma flexível no Firestore
  static Future<void> _updateFirestore(OfflineUploadTask task, String url) async {
    final docRef = FirebaseFirestore.instance.doc(task.firestoreDocPath);

    if (task.firestoreField == 'photos') {
      // Formato de foto da execução (arrayUnion de mapas)
      final fileName = task.additionalData?['fileName'] ?? 'photo.png';
      await docRef.update({
        'photos': FieldValue.arrayUnion([
          {
            'url': url,
            'fileName': fileName,
            'uploadedAt': DateTime.now().toIso8601String(),
          },
        ]),
      });
    } else if (task.firestoreField == 'evidences') {
      // Sub-coleção de evidências do checklist
      final itemId = task.additionalData?['checklistExecutionItemId'] ?? '';
      final fileName = task.additionalData?['fileName'] ?? 'evidence.png';
      final mimeType = task.additionalData?['mimeType'] ?? 'image/png';

      // Cria a evidência diretamente na sub-coleção
      await docRef.collection('evidences').add({
        'checklistExecutionItemId': itemId,
        'url': url,
        'fileName': fileName,
        'mimeType': mimeType,
        'storagePath': task.storagePath,
        'uploadedAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Atualização de campo simples (ex: signature_url, geojson)
      await docRef.update({
        task.firestoreField: url,
      });
    }
    print('📝 Firestore atualizado para: ${task.firestoreDocPath} (${task.firestoreField})');
  }

  /// Carrega a fila salva no SharedPreferences
  static Future<void> _loadQueue() async {
    _queue.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_prefsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonStr);
        for (final item in list) {
          _queue.add(OfflineUploadTask.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    } catch (e) {
      print('⚠️ Falha ao carregar fila offline do SharedPreferences: $e');
    }
  }

  /// Salva o estado atual da fila no SharedPreferences
  static Future<void> _saveQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _queue.map((t) => t.toMap()).toList();
      final jsonStr = jsonEncode(list);
      await prefs.setString(_prefsKey, jsonStr);
    } catch (e) {
      print('⚠️ Falha ao salvar fila offline no SharedPreferences: $e');
    }
  }
}
