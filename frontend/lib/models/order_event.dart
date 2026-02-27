import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

class OrderEvent {
  final String id;
  final String type;
  final String userId;
  final DateTime timestamp;
  final Map<String, dynamic>? payload;

  OrderEvent({
    required this.id,
    required this.type,
    required this.userId,
    required this.timestamp,
    this.payload,
  });

  factory OrderEvent.fromMap(Map<String, dynamic> map, String docId) {
    return OrderEvent(
      id: docId,
      type: map['type'] ?? '',
      userId: map['userId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      payload: map['payload'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'userId': userId,
      'timestamp': FieldValue.serverTimestamp(),
      if (payload != null) 'payload': payload,
    };
  }
}

/// Tipos de evento de auditoria
class OrderEventType {
  static const String created = 'ORDER_CREATED';
  static const String statusChanged = 'STATUS_CHANGED';
  static const String technicianAssigned = 'TECHNICIAN_ASSIGNED';
  static const String checklistItemUpdated = 'CHECKLIST_ITEM_UPDATED';
  static const String photoUploaded = 'PHOTO_UPLOADED';
  static const String executionStarted = 'EXECUTION_STARTED';
  static const String executionCompleted = 'EXECUTION_COMPLETED';

  OrderEventType._();
}
