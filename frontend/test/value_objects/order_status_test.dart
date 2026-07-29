import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

void main() {
  group('OrderStatus', () {
    test('fromString returns correct status', () {
      expect(OrderStatus.fromString('ABERTA'), equals(OrderStatus.aberta));
      expect(OrderStatus.fromString('ATRIBUIDA'), equals(OrderStatus.atribuida));
      expect(OrderStatus.fromString('EM_ANDAMENTO'), equals(OrderStatus.emAndamento));
    });

    test('fromString returns unknown for invalid', () {
      expect(OrderStatus.fromString('INVALID'), equals(OrderStatus.desconhecido));
    });

    test('displayName returns correct name', () {
      expect(OrderStatus.aberta.displayName, equals('Aberta'));
      expect(OrderStatus.emAndamento.displayName, equals('Em Andamento'));
    });

    test('canTransitionTo allows valid transitions', () {
      expect(OrderStatus.aberta.canTransitionTo(OrderStatus.atribuida), isTrue);
      expect(OrderStatus.atribuida.canTransitionTo(OrderStatus.emAndamento), isTrue);
      expect(OrderStatus.emAndamento.canTransitionTo(OrderStatus.emRevisao), isTrue);
      expect(OrderStatus.emRevisao.canTransitionTo(OrderStatus.concluida), isTrue);
    });

    test('canTransitionTo rejects invalid transitions', () {
      expect(OrderStatus.aberta.canTransitionTo(OrderStatus.concluida), isFalse);
    });

    test('isOpen returns correct value', () {
      expect(OrderStatus.aberta.isOpen, isTrue);
      expect(OrderStatus.concluida.isOpen, isFalse);
    });

    test('isFinal returns correct value', () {
      expect(OrderStatus.concluida.isFinal, isTrue);
      expect(OrderStatus.aberta.isFinal, isFalse);
    });
  });
}