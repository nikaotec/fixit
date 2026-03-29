import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:fixit/models/order_event.dart';

void main() {
  group('OrderEvent Model Tests', () {
    test('fromMap parses map correctly handling nulls and Timestamps', () {
      final map = {
        'type': OrderEventType.statusChanged,
        'userId': 'user123',
        'timestamp': Timestamp.fromDate(DateTime(2023, 11, 1, 10, 0)),
        'payload': {'oldStatus': 'ABERTA', 'newStatus': 'EM_ANDAMENTO'},
      };

      final event = OrderEvent.fromMap(map, 'eventDoc1');

      expect(event.id, 'eventDoc1');
      expect(event.type, OrderEventType.statusChanged);
      expect(event.userId, 'user123');
      expect(event.timestamp, DateTime(2023, 11, 1, 10, 0));
      expect(event.payload?['oldStatus'], 'ABERTA');
      expect(event.payload?['newStatus'], 'EM_ANDAMENTO');
    });

    test('toMap converts perfectly inserting serverTimestamp', () {
      final testEvent = OrderEvent(
        id: 'evt1',
        type: OrderEventType.technicianAssigned,
        userId: 'admin1',
        timestamp:
            DateTime.now(), // toMap ignorá isso e usará FieldValue.serverTimestamp()
        payload: {'technicianId': 'techX'},
      );

      final map = testEvent.toMap();

      expect(map['type'], OrderEventType.technicianAssigned);
      expect(map['userId'], 'admin1');
      expect(
        map['timestamp'],
        isA<FieldValue>(),
      ); // Verifica se o FieldValue foi aplicado
      expect(map['payload']['technicianId'], 'techX');
      expect(map.containsKey('id'), false); // ID nao deve ir no mapa
    });

    test('fromMap uses default values when fields are missing', () {
      final map = <String, dynamic>{};

      final event = OrderEvent.fromMap(map, 'doc3');

      expect(event.id, 'doc3');
      expect(event.type, '');
      expect(event.userId, '');
      expect(event.payload, isNull);
      expect(
        event.timestamp,
        isA<DateTime>(),
      ); // Atribui DateTime.now(), logo verifica apenas o tipo
    });
  });
}
