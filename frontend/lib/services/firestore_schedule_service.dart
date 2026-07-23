import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../services/firestore_helper.dart';
import '../domain/entities/technician_availability.dart';
import '../domain/entities/schedule_block.dart';
import '../models/order.dart';

class FirestoreScheduleService {
  static Future<CollectionReference> _availabilitiesCollection() =>
      FirestoreHelper.companyCollection('availabilities');

  static Future<CollectionReference> _blocksCollection() =>
      FirestoreHelper.companyCollection('schedule_blocks');

  static Future<CollectionReference> _ordersCollection() =>
      FirestoreHelper.companyCollection('serviceOrders');

  /// Busca a disponibilidade configurada do técnico
  static Future<TechnicianAvailability> getAvailability(String userId) async {
    final targetId = userId.isNotEmpty ? userId : 'default_tech';
    try {
      final col = await _availabilitiesCollection();
      final doc = await col.doc(targetId).get();
      if (doc.exists && doc.data() != null) {
        return TechnicianAvailability.fromMap(
            doc.data() as Map<String, dynamic>, targetId);
      }
    } catch (_) {}
    return TechnicianAvailability(userId: targetId);
  }

  /// Salva a disponibilidade do técnico
  static Future<void> saveAvailability(TechnicianAvailability availability) async {
    final targetId =
        availability.userId.isNotEmpty ? availability.userId : 'default_tech';
    final col = await _availabilitiesCollection();
    await col.doc(targetId).set(availability.toMap(), SetOptions(merge: true));
  }

  /// Busca bloqueios de um técnico para determinado dia/período
  static Future<List<ScheduleBlock>> getBlocks(String userId, DateTime date) async {
    try {
      final col = await _blocksCollection();
      final startOfDay = DateTime(date.year, date.month, date.day, 0, 0);
      final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final snap = await col
          .where('userId', isEqualTo: userId)
          .where('startDateTime', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();

      return snap.docs
          .map((doc) => ScheduleBlock.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .where((block) => block.endDateTime.isAfter(startOfDay))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Adiciona um novo bloqueio de horário (Folga, Férias, Indisponível, etc)
  static Future<void> addBlock(ScheduleBlock block) async {
    final col = await _blocksCollection();
    await col.doc(block.id.isNotEmpty ? block.id : null).set(block.toMap());
  }

  /// Remove um bloqueio
  static Future<void> deleteBlock(String blockId) async {
    final col = await _blocksCollection();
    await col.doc(blockId).delete();
  }

  /// Escuta em tempo real as OSs atribuídas ao técnico
  static Stream<List<Order>> streamAssignedOrders(String userId) async* {
    final col = await _ordersCollection();
    yield* col.where('responsavel.id', isEqualTo: userId).snapshots().map((snap) {
      return snap.docs
          .map((doc) => Order.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  /// Escuta em tempo real todas as OSs com técnicos atribuídos (visão do gerente)
  static Stream<List<Order>> streamCompanyAssignedOrders() async* {
    final col = await _ordersCollection();
    yield* col.snapshots().map((snap) {
      return snap.docs
          .map((doc) => Order.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .where((o) => o.responsavel != null)
          .toList();
    });
  }

  /// Atualiza o status operacional da OS (ACEITA, EM_DESLOCAMENTO, EM_ATENDIMENTO, CONCLUIDA, RECUSADA, AGUARDANDO_ATRIBUICAO)
  static Future<void> updateOrderStatus(String orderId, String newStatus, {String? reason}) async {
    final col = await _ordersCollection();
    final updateData = <String, dynamic>{
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (newStatus == 'AGUARDANDO_ATRIBUICAO' || newStatus == 'RECUSADA') {
      updateData['responsavel'] = FieldValue.delete();
      updateData['dataPrevista'] = FieldValue.delete();
      if (reason != null) {
        updateData['recusalReason'] = reason;
      }
    }

    await col.doc(orderId).update(updateData);

    // Registra audit log imutável
    final eventsCol = col.doc(orderId).collection('events');
    await eventsCol.add({
      'type': 'STATUS_CHANGED',
      'payload': {'status': newStatus, 'reason': reason},
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Atribui uma OS a um técnico em determinado horário
  static Future<void> assignOrderToTechnician(
      String orderId, String technicianId, DateTime scheduledDate) async {
    final col = await _ordersCollection();
    await col.doc(orderId).update({
      'status': 'AGUARDANDO_ACEITE',
      'responsavel': {'id': technicianId},
      'dataPrevista': Timestamp.fromDate(scheduledDate),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final eventsCol = col.doc(orderId).collection('events');
    await eventsCol.add({
      'type': 'TECHNICIAN_ASSIGNED',
      'payload': {'technicianId': technicianId, 'scheduledDate': scheduledDate.toIso8601String()},
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
