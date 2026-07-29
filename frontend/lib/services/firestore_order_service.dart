import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order.dart';
import '../models/order_event.dart';
import '../utils/checklist_validator.dart';
import 'firestore_helper.dart';
import 'firestore_notification_service.dart';
import 'firestore_technician_service.dart';

/// Serviço de Ordens de Serviço com:
/// - Audit Log imutável (sub-coleção `events`)
/// - Deep Clone do Checklist ao criar OS
/// - Analytics de tempo de execução
/// - Validação de conclusão (todos obrigatórios concluídos)
class FirestoreOrderService {
  static FirebaseAuth _auth = FirebaseAuth.instance;
  static FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Permite injetar os mocks nos testes
  static void initializeForTest(FirebaseAuth auth, [FirebaseFirestore? firestore]) {
    _auth = auth;
    if (firestore != null) {
      _firestore = firestore;
    }
  }

  static FirebaseFirestore get _db => _firestore;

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

  static Stream<List<Order>> streamAll() => streamAllMerged();

  /// Escuta em tempo real tanto as ordens da empresa local quanto ordens atribuídas cross-company
  static Stream<List<Order>> streamAllMerged() {
    late StreamController<List<Order>> controller;
    StreamSubscription? localSub;
    StreamSubscription? assignedSub;
    final Map<String, StreamSubscription> externalSubs = {};

    List<Order> localOrders = [];
    final Map<String, Order> assignedOrdersMap = {};

    void emitMerged() {
      if (controller.isClosed) return;
      final Map<String, Order> allMap = {};
      for (var o in localOrders) {
        allMap[o.id] = o;
      }
      for (var o in assignedOrdersMap.values) {
        allMap[o.id] = o;
      }
      final result = allMap.values.toList()
        ..sort((a, b) {
          final da = a.dataCriacao ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.dataCriacao ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });
      controller.add(result);
    }

    controller = StreamController<List<Order>>.broadcast(
      onListen: () async {
        try {
          final companyCol = await _collection();
          localSub = companyCol.orderBy('dataCriacao', descending: true).snapshots().listen(
            (snap) {
              localOrders = snap.docs
                  .map((doc) => Order.fromMap(doc.data() as Map<String, dynamic>, doc.id))
                  .toList();
              emitMerged();
            },
            onError: (e) => controller.addError(e),
          );

          final user = _auth.currentUser;
          if (user != null) {
            final assignedCol = _db.collection('users').doc(user.uid).collection('assignedOrders');
            assignedSub = assignedCol.snapshots().listen((snap) {
              final currentDocIds = snap.docs.map((d) => d.id).toSet();

              externalSubs.removeWhere((id, sub) {
                if (!currentDocIds.contains(id)) {
                  sub.cancel();
                  assignedOrdersMap.remove(id);
                  return true;
                }
                return false;
              });

              for (var doc in snap.docs) {
                final data = doc.data();
                final orderId = doc.id;
                final sourceCompanyId = data['sourceCompanyId'] as String?;
                if (sourceCompanyId != null && sourceCompanyId.isNotEmpty && !externalSubs.containsKey(orderId)) {
                  externalSubs[orderId] = _db
                      .collection('companies')
                      .doc(sourceCompanyId)
                      .collection('serviceOrders')
                      .doc(orderId)
                      .snapshots()
                      .listen((orderSnap) {
                    if (orderSnap.exists && orderSnap.data() != null) {
                      final orderMap = Map<String, dynamic>.from(orderSnap.data()!);
                      orderMap['sourceCompanyId'] = sourceCompanyId;
                      assignedOrdersMap[orderId] = Order.fromMap(orderMap, orderId);
                    } else {
                      assignedOrdersMap.remove(orderId);
                    }
                    emitMerged();
                  }, onError: (_) {});
                }
              }
              emitMerged();
            }, onError: (_) {});
          }
        } catch (e) {
          controller.addError(e);
        }
      },
      onCancel: () {
        localSub?.cancel();
        assignedSub?.cancel();
        for (var sub in externalSubs.values) {
          sub.cancel();
        }
        externalSubs.clear();
      },
    );

    return controller.stream;
  }

  static Stream<Order?> streamById(String id, {String? sourceCompanyId}) async* {
    if (sourceCompanyId != null && sourceCompanyId.isNotEmpty) {
      yield* _db
          .collection('companies')
          .doc(sourceCompanyId)
          .collection('serviceOrders')
          .doc(id)
          .snapshots()
          .map((doc) {
        if (!doc.exists || doc.data() == null) return null;
        final map = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
        map['sourceCompanyId'] = sourceCompanyId;
        return Order.fromMap(map, doc.id);
      });
    } else {
      final col = await _collection();
      yield* col.doc(id).snapshots().map((doc) {
        if (!doc.exists) return null;
        return Order.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      });
    }
  }

  static Future<Order> getById({required String id, String? sourceCompanyId}) async {
    if (sourceCompanyId != null && sourceCompanyId.isNotEmpty) {
      final doc = await _db
          .collection('companies')
          .doc(sourceCompanyId)
          .collection('serviceOrders')
          .doc(id)
          .get();
      if (!doc.exists || doc.data() == null) throw Exception('Ordem não encontrada');
      final map = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
      map['sourceCompanyId'] = sourceCompanyId;
      return Order.fromMap(map, doc.id);
    }
    final col = await _collection();
    final doc = await col.doc(id).get();
    if (!doc.exists) throw Exception('Ordem não encontrada');
    return Order.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ---------------------------------------------------------------------------
  // Criação de OS com Deep Clone do Checklist
  // ---------------------------------------------------------------------------

  static Future<Order> create({
    required String prioridade,
    required String orderType,
    String? problemDescription,
    String? equipmentBrand,
    String? equipmentModel,
    String? equipamentoId,
    Map<String, dynamic>? equipamentoData,
    String? checklistId,
    Map<String, dynamic>? checklistData,
    String? clienteId,
    Map<String, dynamic>? clienteData,
    String? responsavelId,
    Map<String, dynamic>? responsavelData,
    DateTime? dataPrevista,
  }) async {
    final col = await _collection();

    // Deep Clone: instancia os itens do checklist com completed: false
    final List<Map<String, dynamic>> checklistInstanciado = _cloneChecklist(
      checklistData,
    );

    final companyId = await FirestoreHelper.getCompanyId();
    final isAssignedToSelf = responsavelId == _uid;
    final initialStatus = responsavelId == null
        ? 'ABERTA'
        : (isAssignedToSelf ? 'ATRIBUIDA' : 'PENDENTE_ACEITACAO');
    final acceptanceStatus = responsavelId == null
        ? null
        : (isAssignedToSelf ? 'ACEITO' : 'PENDENTE');

    final data = <String, dynamic>{
      'status': initialStatus,
      'prioridade': prioridade,
      'tipo': orderType,
      'sourceCompanyId': companyId,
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
      if (acceptanceStatus != null) 'acceptanceStatus': acceptanceStatus,
      if (dataPrevista != null)
        'dataPrevista': Timestamp.fromDate(dataPrevista),
      'dataCriacao': FieldValue.serverTimestamp(),
      'criador': {
        'id': _uid,
        'nome': _auth.currentUser?.displayName?.isNotEmpty == true
            ? _auth.currentUser!.displayName
            : (_auth.currentUser?.email?.contains('@') == true
                ? _auth.currentUser!.email!.split('@').first
                : 'Técnico'),
        'name': _auth.currentUser?.displayName?.isNotEmpty == true
            ? _auth.currentUser!.displayName
            : (_auth.currentUser?.email?.contains('@') == true
                ? _auth.currentUser!.email!.split('@').first
                : 'Técnico'),
        if (_auth.currentUser?.email != null) 'email': _auth.currentUser!.email,
      },
    };

    final docId = _generateShortId();
    final docRef = col.doc(docId);
    await docRef.set(data);

    // Audit Log: evento de criação
    await _addEvent(
      orderId: docRef.id,
      col: col,
      type: OrderEventType.created,
      payload: {'prioridade': prioridade, 'tipo': orderType},
    );

    // Se atribuído a outro técnico, notificar e criar referência assignedOrders para cross-company
    if (responsavelId != null && !isAssignedToSelf) {
      try {
        await _db
            .collection('users')
            .doc(responsavelId)
            .collection('assignedOrders')
            .doc(docId)
            .set({
          'orderId': docId,
          'sourceCompanyId': companyId,
          'status': initialStatus,
          'createdAt': FieldValue.serverTimestamp(),
          'creatorId': _uid,
        });
      } catch (e) {
        print('Aviso: Não foi possível criar referência assignedOrders ($e)');
      }

      await FirestoreNotificationService.sendNotification(
        targetUserId: responsavelId,
        title: 'Nova Ordem de Serviço Atribuída',
        body: 'Você recebeu a Ordem de Serviço #$docId. Acesse para aceitar ou recusar.',
        orderId: docId,
        type: 'ORDER_ASSIGNED',
      );
    }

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
    String? sourceCompanyId,
  }) async {
    final CollectionReference col;
    if (sourceCompanyId != null && sourceCompanyId.isNotEmpty) {
      col = _db.collection('companies').doc(sourceCompanyId).collection('serviceOrders');
    } else {
      col = await _collection();
    }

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

  /// Aceitar atribuição da Ordem de Serviço pelo Técnico (+50 XP)
  static Future<void> acceptOrder({
    required String orderId,
    required String technicianId,
    String? sourceCompanyId,
  }) async {
    final CollectionReference col;
    if (sourceCompanyId != null && sourceCompanyId.isNotEmpty) {
      col = _db.collection('companies').doc(sourceCompanyId).collection('serviceOrders');
    } else {
      col = await _collection();
    }
    final docSnap = await col.doc(orderId).get();
    final docData = docSnap.data() as Map<String, dynamic>?;

    await col.doc(orderId).update({
      'acceptanceStatus': 'ACEITO',
      'status': 'ATRIBUIDA',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      await _db
          .collection('users')
          .doc(technicianId)
          .collection('assignedOrders')
          .doc(orderId)
          .update({
        'status': 'ATRIBUIDA',
        'acceptanceStatus': 'ACEITO',
      });
    } catch (_) {}

    // Concede +50 XP ao técnico pela aceitação
    await FirestoreTechnicianService.updateTechnicianXp(
      technicianId: technicianId,
      deltaXp: 50,
      reason: 'Aceite de Ordem de Serviço #$orderId',
      orderId: orderId,
    );

    // Audit Log
    await _addEvent(
      orderId: orderId,
      col: col,
      type: OrderEventType.statusChanged,
      payload: {
        'de': 'PENDENTE',
        'para': 'ACEITO',
        'acao': 'Técnico aceitou a Ordem de Serviço (+50 XP)',
        'technicianId': technicianId,
      },
    );

    // Notificar o Criador/Gestor da OS
    final criadorId = docData?['criador']?['id'] as String?;
    final techName = docData?['responsavel']?['name'] as String? ?? 'Técnico';
    if (criadorId != null && criadorId.isNotEmpty && criadorId != technicianId) {
      await FirestoreNotificationService.sendNotification(
        targetUserId: criadorId,
        title: 'Ordem de Serviço Aceita',
        body: 'O técnico $techName ACEITOU a Ordem de Serviço #$orderId (+50 XP).',
        orderId: orderId,
        type: 'ORDER_ACCEPTED',
      );
    }
  }

  /// Recusar atribuição da Ordem de Serviço pelo Técnico (-30 XP)
  /// A OS retorna para o status 'ABERTA' para que possa ser reatribuída a outro técnico ou aceita pelo criador.
  static Future<void> declineOrder({
    required String orderId,
    required String technicianId,
    String? reason,
    String? sourceCompanyId,
  }) async {
    final CollectionReference col;
    if (sourceCompanyId != null && sourceCompanyId.isNotEmpty) {
      col = _db.collection('companies').doc(sourceCompanyId).collection('serviceOrders');
    } else {
      col = await _collection();
    }
    final docSnap = await col.doc(orderId).get();
    final docData = docSnap.data() as Map<String, dynamic>?;

    await col.doc(orderId).update({
      'acceptanceStatus': 'RECUSADO',
      'status': 'ABERTA',
      'responsavelId': FieldValue.delete(),
      'responsavel': FieldValue.delete(),
      if (reason != null && reason.trim().isNotEmpty) 'recusalReason': reason.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      await _db
          .collection('users')
          .doc(technicianId)
          .collection('assignedOrders')
          .doc(orderId)
          .delete();
    } catch (_) {}

    // Deduz -30 XP do técnico pela recusa
    await FirestoreTechnicianService.updateTechnicianXp(
      technicianId: technicianId,
      deltaXp: -30,
      reason: 'Recusa de Ordem de Serviço #$orderId (-30 XP)',
      orderId: orderId,
    );

    // Audit Log
    await _addEvent(
      orderId: orderId,
      col: col,
      type: OrderEventType.statusChanged,
      payload: {
        'de': 'PENDENTE',
        'para': 'ABERTA',
        'motivo': reason ?? 'Sem motivo informado',
        'technicianId': technicianId,
      },
    );

    // Notificar o Criador/Gestor da OS
    final criadorId = docData?['criador']?['id'] as String?;
    final techName = docData?['responsavel']?['name'] as String? ?? 'Técnico';
    final reasonText = (reason != null && reason.trim().isNotEmpty) ? ' Motivo: $reason' : '';

    if (criadorId != null && criadorId.isNotEmpty && criadorId != technicianId) {
      await FirestoreNotificationService.sendNotification(
        targetUserId: criadorId,
        title: 'Ordem de Serviço Recusada',
        body: 'O técnico $techName RECUSOU a Ordem de Serviço #$orderId (-30 XP). A ordem voltou a ficar ABERTA para reatribuição.$reasonText',
        orderId: orderId,
        type: 'ORDER_DECLINED',
      );
    }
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
  // Repasse de Ordem de Serviço (Collaboration)
  // ---------------------------------------------------------------------------

  static Future<void> reassignOrder({
    required String orderId,
    required String targetTechnicianId,
    required String targetTechnicianName,
    required String reassignedById,
    String? reason,
  }) async {
    final col = await _collection();
    final updates = <String, dynamic>{
      'responsavel': {'id': targetTechnicianId, 'name': targetTechnicianName},
      'responsavelId': targetTechnicianId,
      'reassignedById': reassignedById,
      'status': 'REPASSADA',
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (reason != null && reason.trim().isNotEmpty) {
      updates['reassignmentReason'] = reason;
    }

    await col.doc(orderId).update(updates);

    await _addEvent(
      orderId: orderId,
      col: col,
      type: 'orderReassigned',
      payload: {
        'toId': targetTechnicianId,
        'toName': targetTechnicianName,
        'fromId': reassignedById,
        'reason': reason,
      },
    );
  }

  /// Atualiza campos específicos da Ordem de Serviço quando em estado Editável
  static Future<void> updateOrderFields({
    required String orderId,
    required Map<String, dynamic> fields,
  }) async {
    final col = await _collection();
    final Map<String, dynamic> updates = Map<String, dynamic>.from(fields);
    updates['updatedAt'] = FieldValue.serverTimestamp();

    await col.doc(orderId).update(updates);

    await _addEvent(
      orderId: orderId,
      col: col,
      type: OrderEventType.statusChanged,
      payload: {
        'acao': 'Informações da OS foram editadas pelo usuário',
        'campos': fields.keys.toList(),
      },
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

  static String _generateShortId() {
    final now = DateTime.now();
    final datePart =
        '${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final randomPart = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'OS-$datePart-$randomPart';
  }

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
