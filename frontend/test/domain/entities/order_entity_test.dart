import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

void main() {
  group('OrderEntity', () {
    final testOrder = OrderEntity(
      id: OrderId('OS-250506-0001'),
      status: OrderStatus.aberta,
      priority: Priority.media,
      orderType: OrderType.manutencao,
      problemDescription: 'Problema no equipamento',
      createdAt: DateTime(2025, 6, 1),
    );

    test('create with required fields', () {
      expect(testOrder.id.value, equals('OS-250506-0001'));
      expect(testOrder.status, equals(OrderStatus.aberta));
    });

    test('canStart returns correct value', () {
      expect(testOrder.canStart, isFalse);
      final assigned = testOrder.copyWith(status: OrderStatus.atribuida);
      expect(assigned.canStart, isTrue);
    });

    test('canComplete returns correct value when in progress', () {
      final inProgress = testOrder.copyWith(
        status: OrderStatus.emAndamento,
        checklistExecution: [
          ChecklistItemExecution(
            id: 'item-1',
            description: 'Teste',
            required: true,
            requiredPhoto: false,
            critical: false,
            completed: true,
          ),
        ],
      );
      expect(inProgress.canComplete, isTrue);
    });

    test('isOpen returns correct value', () {
      expect(testOrder.isOpen, isTrue);
      expect(testOrder.copyWith(status: OrderStatus.concluida).isOpen, isFalse);
    });

    test('isFinal returns correct value', () {
      expect(testOrder.isFinal, isFalse);
      expect(testOrder.copyWith(status: OrderStatus.concluida).isFinal, isTrue);
    });

    test('transitionTo validates status transition', () {
      expect(
        () => testOrder.transitionTo(OrderStatus.concluida),
        throwsA(isA<InvalidStatusTransitionError>()),
      );
    });

    test('copyWith creates new instance', () {
      final copy = testOrder.copyWith(
        problemDescription: 'Nova descrição',
      );
      expect(copy.problemDescription, equals('Nova descrição'));
      expect(copy.id, equals(testOrder.id));
    });
  });
}