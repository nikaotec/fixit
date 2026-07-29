import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/usecases/order/create_order_usecase.dart';
import 'package:fixit/domain/usecases/order/get_orders_usecase.dart';
import 'package:fixit/domain/usecases/order/update_order_status_usecase.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

class MockOrderRepository extends Mock implements OrderRepository {}

class FakeOrderEntity extends Fake implements OrderEntity {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeOrderEntity());
  });

  group('Order Integration Tests', () {
    late MockOrderRepository mockRepository;
    late CreateOrderUseCase createUseCase;
    late GetOrdersUseCase getUseCase;
    late UpdateOrderStatusUseCase updateUseCase;

    setUp(() {
      mockRepository = MockOrderRepository();
      createUseCase = CreateOrderUseCase(mockRepository);
      getUseCase = GetOrdersUseCase(mockRepository);
      updateUseCase = UpdateOrderStatusUseCase(mockRepository);
    });

    test('CreateOrderUseCase + GetOrdersUseCase flow', () async {
      final params = CreateOrderParams(
        priority: Priority.alta,
        orderType: OrderType.manutencao,
        creatorId: 'user-001',
      );

      final createdOrder = OrderEntity(
        id: OrderId.generate(),
        status: OrderStatus.aberta,
        priority: Priority.alta,
        orderType: OrderType.manutencao,
      );

      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => createdOrder);
      when(() => mockRepository.getAll())
          .thenAnswer((_) async => [createdOrder]);

      final result = await createUseCase(params);
      expect(result.isRight(), isTrue);

      final getResult = await getUseCase(const NoParams());
      expect(getResult.isRight(), isTrue);
    });

    test('UpdateOrderStatusUseCase updates status', () async {
      final orderId = OrderId('OS-INTEGRATE-001');
      final existingOrder = OrderEntity(
        id: orderId,
        status: OrderStatus.aberta,
        priority: Priority.media,
        orderType: OrderType.manutencao,
      );

      final updatedOrder = OrderEntity(
        id: existingOrder.id,
        status: OrderStatus.atribuida,
        priority: existingOrder.priority,
        orderType: existingOrder.orderType,
      );

      when(() => mockRepository.getById(orderId))
          .thenAnswer((_) async => existingOrder);
      when(() => mockRepository.save(any()))
          .thenAnswer((_) async => updatedOrder);

      final result = await updateUseCase(UpdateOrderStatusParams(
        orderId: orderId,
        newStatus: OrderStatus.atribuida,
      ));

      expect(result.isRight(), isTrue);
    });

    test('UpdateOrderStatusUseCase returns failure when order not found', () async {
      final orderId = OrderId('OS-INVALID');

      when(() => mockRepository.getById(orderId))
          .thenAnswer((_) async => null);

      final result = await updateUseCase(UpdateOrderStatusParams(
        orderId: orderId,
        newStatus: OrderStatus.concluida,
      ));

      expect(result.isLeft(), isTrue);
    });
  });
}