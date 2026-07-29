import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fixit/domain/usecases/order/create_order_usecase.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/repositories/order_repository.dart';

class MockOrderRepository extends Mock implements OrderRepository {}

class FakeOrderEntity extends Fake implements OrderEntity {}

void main() {
  late CreateOrderUseCase useCase;
  late MockOrderRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeOrderEntity());
  });

  setUp(() {
    mockRepository = MockOrderRepository();
    useCase = CreateOrderUseCase(mockRepository);
  });

  group('CreateOrderUseCase', () {
    test('validates creatorId is not empty', () async {
      when(() => mockRepository.save(any())).thenAnswer((_) async => FakeOrderEntity());

      final result = await useCase(CreateOrderParams(
        priority: Priority.media,
        orderType: OrderType.manutencao,
        creatorId: '',
      ));

      expect(result.isLeft(), isTrue);
    });

    test('saves order when valid', () async {
      when(() => mockRepository.save(any())).thenAnswer((_) async => FakeOrderEntity());

      final result = await useCase(CreateOrderParams(
        priority: Priority.media,
        orderType: OrderType.manutencao,
        creatorId: 'user-001',
      ));

      expect(result.isRight(), isTrue);
    });
  });
}