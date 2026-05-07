import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

void main() {
  group('OrderId', () {
    test('create from valid string', () {
      final orderId = OrderId('OS-250506-0001');
      expect(orderId.value, equals('OS-250506-0001'));
    });

    test('generate creates valid id', () {
      final orderId = OrderId.generate();
      expect(orderId.value, startsWith('OS-'));
      expect(orderId.value.length, greaterThan(10));
    });

    test('isValid returns true for valid id', () {
      final orderId = OrderId('OS-250506-0001');
      expect(orderId.isValid, isTrue);
    });

    test('isValid returns false for empty id', () {
      final orderId = OrderId('');
      expect(orderId.isValid, isFalse);
    });

    test('isValid returns false for short id', () {
      final orderId = OrderId('OS-1');
      expect(orderId.isValid, isFalse);
    });

    test('equality works correctly', () {
      final id1 = OrderId('OS-250506-0001');
      final id2 = OrderId('OS-250506-0001');
      final id3 = OrderId('OS-250506-0002');
      
      expect(id1, equals(id2));
      expect(id1, isNot(equals(id3)));
    });

    test('hashCode is consistent', () {
      final id1 = OrderId('OS-250506-0001');
      final id2 = OrderId('OS-250506-0001');
      
      expect(id1.hashCode, equals(id2.hashCode));
    });

    test('toString returns value', () {
      final orderId = OrderId('OS-250506-0001');
      expect(orderId.toString(), contains('OS-250506-0001'));
    });
  });
}