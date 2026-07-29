import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fixit/domain/usecases/order/get_orders_usecase.dart';
import 'package:fixit/domain/usecases/usecase.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

class MockOrderRepository extends Mock implements OrderRepository {}

void main() {
  late GetOrdersUseCase useCase;
  late MockOrderRepository mockRepository;

  setUp(() {
    mockRepository = MockOrderRepository();
    useCase = GetOrdersUseCase(mockRepository);
  });

  group('GetOrdersUseCase', () {
    test('returns orders from repository', () async {
      final testOrders = <OrderEntity>[];
      
      when(() => mockRepository.getAll()).thenAnswer((_) async => testOrders);

      final result = await useCase(const NoParams());

      expect(result.isRight(), isTrue);
      verify(() => mockRepository.getAll()).called(1);
    });

    test('returns failure when repository throws', () async {
      when(() => mockRepository.getAll()).thenThrow(Exception('error'));

      final result = await useCase(const NoParams());

      expect(result.isLeft(), isTrue);
    });
  });
}