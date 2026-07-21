import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class GestureDetectionService {
  static final GestureDetectionService _instance = GestureDetectionService._internal();
  factory GestureDetectionService() => _instance;
  GestureDetectionService._internal();

  static const MethodChannel _methodChannel = MethodChannel('com.fixit.app/gesture_control');
  static const EventChannel _eventChannel = EventChannel('com.fixit.app/gesture_events');

  final ValueNotifier<bool> isSensorActive = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isListening = ValueNotifier<bool>(false);
  final ValueNotifier<String?> lastDetectedGesture = ValueNotifier<String?>(null);
  final ValueNotifier<String> debugStats = ValueNotifier<String>('Câmera pronta...');

  final StreamController<String> _gestureStreamController = StreamController<String>.broadcast();
  Stream<String> get gestureStream => _gestureStreamController.stream;

  StreamSubscription? _eventSubscription;
  Timer? _autoSleepTimer;
  static const Duration _autoSleepDuration = Duration(minutes: 3);

  /// Prepara o arquivo do modelo copiando-o dos assets para a pasta local e ativa o serviço nativo
  Future<void> startDetection() async {
    if (isSensorActive.value) return;

    try {
      final permissionStatus = await Permission.camera.request();
      if (!permissionStatus.isGranted) {
        debugStats.value = '⚠️ Permissão de câmera negada';
        print('❌ Permissão de câmera não concedida. O sensor não pode ser iniciado.');
        return;
      }

      isSensorActive.value = true;
      lastDetectedGesture.value = null;
      debugStats.value = 'Iniciando câmera...';

      // Copia o modelo para o armazenamento local para que o MediaPipe possa lê-lo via mmap nativo
      final String modelPath = await _prepareModelFile();

      // Solicita a inicialização nativa passando o caminho do modelo
      await _methodChannel.invokeMethod('start', {'modelPath': modelPath});

      // Se conecta ao stream de eventos nativos
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        _onNativeEvent,
        onError: (err) {
          print('❌ Erro no canal de eventos de gestos: $err');
          debugStats.value = 'Erro: $err';
          stopDetection();
        },
      );

      _resetAutoSleepTimer();
      print('🚀 Serviço de detecção de gestos inicializado.');
    } catch (e) {
      print('❌ Falha ao iniciar detecção de gestos: $e');
      isSensorActive.value = false;
      debugStats.value = 'Erro ao iniciar: $e';
      rethrow;
    }
  }

  /// Desliga o sensor nativo de câmera e libera os recursos
  Future<void> stopDetection() async {
    if (!isSensorActive.value) return;

    try {
      _autoSleepTimer?.cancel();
      _eventSubscription?.cancel();
      _eventSubscription = null;

      await _methodChannel.invokeMethod('stop');
      isSensorActive.value = false;
      isListening.value = false;
      lastDetectedGesture.value = null;
      debugStats.value = 'Sensor desligado';
      print('📴 Serviço de detecção de gestos finalizado.');
    } catch (e) {
      print('❌ Falha ao parar detecção de gestos: $e');
    }
  }

  /// Trata os eventos enviados pelo código nativo (Android/iOS)
  void _onNativeEvent(dynamic event) {
    if (event is Map) {
      final String type = event['type'] ?? '';

      if (type == 'status') {
        final String status = event['value'] ?? '';
        if (status == 'active') {
          isListening.value = true;
          debugStats.value = '🟢 Câmera Ativa';
        } else if (status == 'inactive') {
          isListening.value = false;
          debugStats.value = '📴 Câmera Inativa';
        } else if (status.startsWith('frame:')) {
          final frame = status.split(':')[1];
          debugStats.value = '🎥 Analisando frames (Q: $frame)';
        } else if (status.startsWith('debug:')) {
          final data = status.substring(6);
          debugStats.value = '👁️ $data';
        } else if (status.startsWith('error:')) {
          isListening.value = false;
          isSensorActive.value = false;
          debugStats.value = '⚠️ Câmera/Gestos indisponíveis neste emulador';
        }
      } else if (type == 'gesture') {
        final String gesture = event['value'] ?? '';

        lastDetectedGesture.value = gesture;
        debugStats.value = '🖐️ Gesto Ativo: $gesture';
        _gestureStreamController.add(gesture);

        // Emite retorno tátil curto e reativa o timer de auto-sleep
        HapticFeedback.mediumImpact();
        _resetAutoSleepTimer();
      }
    }
  }

  /// Copia o arquivo .task dos assets para o sistema de arquivos local
  Future<String> _prepareModelFile() async {
    final directory = await getApplicationSupportDirectory();
    final file = File('${directory.path}/gesture_recognizer.task');

    if (!await file.exists()) {
      print('📦 Copiando arquivo de modelo do asset para o armazenamento local...');
      final byteData = await rootBundle.load('assets/models/gesture_recognizer.task');
      await file.writeAsBytes(
        byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
        flush: true,
      );
    }

    return file.path;
  }

  /// Reseta o temporizador de inatividade do sensor
  void _resetAutoSleepTimer() {
    _autoSleepTimer?.cancel();
    _autoSleepTimer = Timer(_autoSleepDuration, () {
      print('💤 Nenhuma atividade detectada em 3 minutos. Colocando sensor de gestos para dormir.');
      stopDetection();
    });
  }

  /// Limpa os recursos do singleton ao encerrar (útil em testes)
  void dispose() {
    _autoSleepTimer?.cancel();
    _eventSubscription?.cancel();
    _gestureStreamController.close();
  }
}
