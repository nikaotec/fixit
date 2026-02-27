import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order.dart';
import '../models/order_event.dart';
import '../utils/checklist_validator.dart';
import 'firestore_helper.dart';

/// Serviço de Ordens de Serviço com:
/// - Audit Log imutável (sub-coleção `events`)
/// - Deep Clone do Checklist ao criar OS
/// - Analytics de tempo de execução
/// - Validação de conclusão (todos obrigatórios concluídos)
class FirestoreOrderService {
  static final _auth = FirebaseAuth.instance;

  static Future<CollectionReference> _collection() =>
      FirestoreHelper.companyCollection('serviceOrders');

  static String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');
    return user.uid;
  }

  // ---------------------------------------------------------------------------
  // Leitura
  // ---------------------------------------------------------------------------

  static Future<List<Order>> getAll() async {
    final col = await _collection();
    final snapshot = await col.orderBy('dataCriacao', descending: true).get();
    return snapshot.docs
        .map((doc) => Order.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  static Stream<List<Order>> streamAll() async* {
    final col = await _collection();
    yield* col
        .orderBy('dataCriacao', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) =>
                    Order.fromMap(doc.data() as Map<String, dynamic>, doc.id),
              )
              .toList(),
        );
  }

  static Stream<Order?> streamById(String id) async* {
    final col = await _collection();
    yield* col.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Order.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  static Future<Order> getById({required String id}) async {
    final col = await _collection();
    final doc = await col.doc(id).get();
    if (!doc.exists) throw Exception('Ordem não encontrada');
    return Order.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ---------------------------------------------------------------------------
  // Criação com Deep Clone do Checklist
  // ---------------------------------------------------------------------------

  static Future<Order> create({
    String? equipamentoId,
    String? checklistId,
    String? clienteId,
    String? responsavelId,
    required String prioridade,
    required String orderType,
    String? problemDescription,
    String? equipmentBrand,
    String? equipmentModel,
    DateTime? dataPrevista,
    Map<String, dynamic>? equipamentoData,
    Map<String, dynamic>? checklistData,
    Map<String, dynamic>? clienteData,
    Map<String, dynamic>? responsavelData,
  }) async {
    final col = await _collection();

    // Deep Clone: instancia os itens do checklist com completed: false
    final List<Map<String, dynamic>> checklistInstanciado = _cloneChecklist(
      checklistData,
    );

    final data = <String, dynamic>{
      'status': 'ABERTA',
      'prioridade': prioridade,
      'tipo': orderType,
      if (problemDescription != null && problemDescription.trim().isNotEmpty)
        'problemDescription': problemDescription.trim(),
      if (equipmentBrand != null && equipmentBrand.trim().isNotEmpty)
        'equipmentBrand': equipmentBrand.trim(),
      if (equipmentModel != null && equipmentModel.trim().isNotEmpty)
        'equipmentModel': equipmentModel.trim(),
      if (equipamentoId != null) 'equipamentoId': equipamentoId,
      if (equipamentoData != null) 'equipamento': equipamentoData,
      if (checklistId != null) 'checklistId': checklistId,
      if (checklistData != null) 'checklist': checklistData,
      'checklistInstanciado': checklistInstanciado,
      if (clienteId != null) 'clienteId': clienteId,
      if (clienteData != null) 'cliente': clienteData,
      if (responsavelId != null) 'responsavelId': responsavelId,
      if (responsavelData != null) 'responsavel': responsavelData,
      if (dataPrevista != null)
        'dataPrevista': Timestamp.fromDate(dataPrevista),
      'dataCriacao': FieldValue.serverTimestamp(),
      'criador': {'id': _uid},
    };

    final docRef = await col.add(data);

    // Audit Log: evento de criação
    await _addEvent(
      orderId: docRef.id,
      col: col,
      type: OrderEventType.created,
      payload: {'prioridade': prioridade, 'tipo': orderType},
    );

    final snap = await docRef.get();
    return Order.fromMap(snap.data() as Map<String, dynamic>, snap.id);
  }

  // ---------------------------------------------------------------------------
  // Atualização de Status com Audit Log e Analytics
  // ---------------------------------------------------------------------------

  static Future<void> updateStatus({
    required String id,
    required String status,
    String? previousStatus,
  }) async {
    final col = await _collection();

    // Validação antes de concluir
    if (status == 'CONCLUIDA') {
      await _validateCompletionOrThrow(id, col);
    }

    final Map<String, dynamic> updates = {
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Analytics: marca início da execução
    if (status == 'EM_ANDAMENTO') {
      updates['dataInicioExecucao'] = FieldValue.serverTimestamp();
    }

    // Analytics: calcula tempo de execução ao concluir
    if (status == 'CONCLUIDA') {
      updates['dataFinalizacao'] = FieldValue.serverTimestamp();

      // Busca dataInicioExecucao para calcular duração
      final doc = await col.doc(id).get();
      final data = doc.data() as Map<String, dynamic>?;
      final inicioTs = data?['dataInicioExecucao'] as Timestamp?;
      if (inicioTs != null) {
        final agora = DateTime.now();
        final duracao = agora.difference(inicioTs.toDate());
        updates['tempoExecucaoMinutos'] = duracao.inMinutes;
      }
    }

    await col.doc(id).update(updates);

    // Audit Log
    await _addEvent(
      orderId: id,
      col: col,
      type: OrderEventType.statusChanged,
      payload: {'de': previousStatus ?? 'DESCONHECIDO', 'para': status},
    );
  }

  // ---------------------------------------------------------------------------
  // Atualização de item do checklist instanciado
  // ---------------------------------------------------------------------------

  static Future<void> updateChecklistItem({
    required String orderId,
    required ChecklistItemInstanciado item,
  }) async {
    final col = await _collection();
    final doc = await col.doc(orderId).get();
    final data = doc.data() as Map<String, dynamic>;

    final lista = (data['checklistInstanciado'] as List<dynamic>? ?? [])
        .map((i) => ChecklistItemInstanciado.fromMap(i as Map<String, dynamic>))
        .toList();

    final idx = lista.indexWhere((i) => i.id == item.id);
    if (idx != -1) lista[idx] = item;

    await col.doc(orderId).update({
      'checklistInstanciado': lista.map((i) => i.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _addEvent(
      orderId: orderId,
      col: col,
      type: OrderEventType.checklistItemUpdated,
      payload: {
        'itemId': item.id,
        'descricao': item.descricao,
        'completed': item.completed,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Atribuição de Técnico
  // ---------------------------------------------------------------------------

  static Future<void> assignTechnician({
    required String orderId,
    required String technicianId,
    required String technicianName,
  }) async {
    final col = await _collection();
    await col.doc(orderId).update({
      'responsavel': {'id': technicianId, 'name': technicianName},
      'responsavelId': technicianId,
      'status': 'ATRIBUIDA',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _addEvent(
      orderId: orderId,
      col: col,
      type: OrderEventType.technicianAssigned,
      payload: {'tecnicoId': technicianId, 'tecnicoNome': technicianName},
    );
  }

  // ---------------------------------------------------------------------------
  // Leitura do Audit Log
  // ---------------------------------------------------------------------------

  static Future<List<OrderEvent>> getEvents(String orderId) async {
    final col = await _collection();
    final eventsCol = col.doc(orderId).collection('events');
    final snap = await eventsCol.orderBy('timestamp').get();
    return snap.docs
        .map((doc) => OrderEvent.fromMap(doc.data(), doc.id))
        .toList();
  }

  static Stream<List<OrderEvent>> streamEvents(String orderId) async* {
    final col = await _collection();
    final eventsCol = col.doc(orderId).collection('events');
    yield* eventsCol
        .orderBy('timestamp')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderEvent.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  // ---------------------------------------------------------------------------
  // Helpers privados
  // ---------------------------------------------------------------------------

  /// Deep Clone: copia os itens do template adicionando campos de execução.
  static List<Map<String, dynamic>> _cloneChecklist(
    Map<String, dynamic>? checklistData,
  ) {
    if (checklistData == null) return [];
    final itens = checklistData['itens'] as List<dynamic>? ?? [];
    return itens.map((item) {
      final map = item as Map<String, dynamic>;
      return {
        'id': map['id'],
        'descricao': map['descricao'],
        'obrigatorio': map['critico'] ?? false,
        'obrigatorioFoto': map['obrigatorioFoto'] ?? false,
        'critico': map['critico'] ?? false,
        'completed': false,
        'fotoUrl': null,
        'observacao': null,
      };
    }).toList();
  }

  /// Valida que todos os itens obrigatórios estão concluídos antes de fechar a OS.
  static Future<void> _validateCompletionOrThrow(
    String orderId,
    CollectionReference col,
  ) async {
    final doc = await col.doc(orderId).get();
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return;

    final itens = (data['checklistInstanciado'] as List<dynamic>? ?? [])
        .map((i) => ChecklistItemInstanciado.fromMap(i as Map<String, dynamic>))
        .toList();

    final result = ChecklistValidator.validate(itens);
    if (!result.isValid) {
      throw Exception('Checklist incompleto:\n${result.errorMessage}');
    }
  }

  /// Adiciona um evento imutável na sub-coleção `events` da OS.
  static Future<void> _addEvent({
    required String orderId,
    required CollectionReference col,
    required String type,
    Map<String, dynamic>? payload,
  }) async {
    final eventsCol = col.doc(orderId).collection('events');
    await eventsCol.add({
      'type': type,
      'userId': _uid,
      'timestamp': FieldValue.serverTimestamp(),
      if (payload != null) 'payload': payload,
    });
  }
}
