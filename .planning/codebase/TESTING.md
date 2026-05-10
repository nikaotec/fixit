# Testing Patterns

**Analysis Date:** 2026-05-10

## Test Framework

**Test Runner:**
- `flutter_test` (included in Flutter SDK)
- `integration_test` for end-to-end tests

**Run Commands:**
```bash
flutter test                    # Run all tests
flutter test test/path/         # Run specific test file
flutter test --reporter expanded # Detailed output
flutter test --coverage         # Generate coverage report
```

## Mocking

**Framework:** `mocktail` v1.0.4

**Key Pattern:** Use `Mock` classes with `implements` and `registerFallbackValue` for type-safe mocking

```dart
import 'package:mocktail/mocktail.dart';

// Mock class for interface
class MockOrderRepository extends Mock implements OrderRepository {}

// Fake for fallback registration
class FakeOrderEntity extends Fake implements OrderEntity {}

void main() {
  late MockOrderRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeOrderEntity());
  });

  setUp(() {
    mockRepository = MockOrderRepository();
  });
}
```

## Test File Organization

**Location:** `test/` directory mirrors `lib/` structure

| Source | Test |
|--------|------|
| `lib/domain/entities/order/order_entity.dart` | `test/domain/entities/order_entity_test.dart` |
| `lib/data/mappers/order_mapper.dart` | `test/data/mappers/order_mapper_test.dart` |
| `lib/domain/usecases/order/create_order_usecase.dart` | `test/domain/usecases/order/create_order_usecase_test.dart` |
| `lib/data/repositories/firestore_route_repository.dart` | `test/data/repositories/firestore_route_repository_test.dart` |
| `lib/services/firestore_order_service.dart` | `test/services/firestore_order_service_test.dart` |

**Naming Convention:** `*_test.dart`

**Integration Tests:** `integration_test/` directory

## Test Structure

**Standard Pattern:**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fixit/domain/entities/order/order_entity.dart';

class MockOrderEntity extends Mock implements OrderEntity {}

void main() {
  group('OrderEntity', () {
    // Shared setup
    late OrderEntity testOrder;

    setUp(() {
      testOrder = OrderEntity(
        id: OrderId('OS-250506-0001'),
        status: OrderStatus.aberta,
        priority: Priority.media,
        orderType: OrderType.manutencao,
      );
    });

    group('canStart', () {
      test('returns correct value', () {
        // Arrange (in setUp)
        // Act
        final result = testOrder.canStart;
        // Assert
        expect(result, isFalse);
      });

      test('returns true when assigned', () {
        final assigned = testOrder.copyWith(status: OrderStatus.atribuida);
        expect(assigned.canStart, isTrue);
      });
    });

    group('copyWith', () {
      test('creates new instance with updated fields', () {
        final copy = testOrder.copyWith(
          problemDescription: 'Nova descrição',
        );
        expect(copy.problemDescription, equals('Nova descrição'));
        expect(copy.id, equals(testOrder.id));
      });
    });
  });
}
```

## Test Grouping

**Pattern:** Nested `group()` for logical organization

```dart
void main() {
  group('FirestoreRouteRepository', () {
    group('calculateRoute', () {
      test('returns empty route for empty orders list', () async {
        // ...
      });
    });

    group('cache operations', () {
      test('getCachedRoute returns null for non-existent cache', () async {
        // ...
      });

      test('cacheRoute stores and retrieves route', () async {
        // ...
      });
    });

    group('_generateOrdersHash', () {
      test('generates same hash regardless of order', () {
        // ...
      });
    });
  });
}
```

## Firebase Testing

**Mock Libraries:**
- `fake_cloud_firestore` v3.1.0 - Mock Firestore
- `firebase_auth_mocks` v0.14.1 - Mock Firebase Auth

**Pattern:**

```dart
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fixit/services/firestore_helper.dart';
import 'package:fixit/services/firestore_order_service.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    mockUser = MockUser(uid: 'user123');
    mockAuth = MockFirebaseAuth(mockUser: mockUser, signedIn: true);

    FirestoreHelper.initializeForTest(fakeFirestore, mockAuth);
    FirestoreOrderService.initializeForTest(mockAuth);

    // Setup initial data
    await fakeFirestore.collection('users').doc('user123').set({
      'companyId': 'company456',
    });
  });

  test('createOrder saves deep-cloned checklist and creates audit log', () async {
    final checklistData = {
      'id': 'chk1',
      'nome': 'Manutenção Padrão',
      'itens': [
        {
          'id': 'item1',
          'descricao': 'Limpar filtros',
          'critico': true,
          'obrigatorioFoto': true,
        },
      ],
    };

    final order = await FirestoreOrderService.create(
      prioridade: 'ALTA',
      orderType: 'PREVENTIVA',
      checklistData: checklistData,
      checklistId: 'chk1',
    );

    expect(order.priority, 'ALTA');
    expect(order.checklistInstanciado.length, 1);
  });
}
```

## Common Test Patterns

### Entity Tests

```dart
test('create with required fields', () {
  final order = OrderEntity(
    id: OrderId('OS-001'),
    status: OrderStatus.aberta,
    priority: Priority.alta,
    orderType: OrderType.manutencao,
  );

  expect(order.id.value, equals('OS-001'));
  expect(order.status, equals(OrderStatus.aberta));
});

test('canStart returns correct value', () {
  expect(testOrder.canStart, isFalse);
  final assigned = testOrder.copyWith(status: OrderStatus.atribuida);
  expect(assigned.canStart, isTrue);
});

test('transitionTo validates status transition', () {
  expect(
    () => testOrder.transitionTo(OrderStatus.concluida),
    throwsA(isA<InvalidStatusTransitionError>()),
  );
});
```

### Value Object Tests

```dart
test('create from valid string', () {
  final orderId = OrderId('OS-250506-0001');
  expect(orderId.value, equals('OS-250506-0001'));
});

test('isValid returns false for empty id', () {
  final orderId = OrderId('');
  expect(orderId.isValid, isFalse);
});

test('equality works correctly', () {
  final id1 = OrderId('OS-250506-0001');
  final id2 = OrderId('OS-250506-0001');

  expect(id1, equals(id2));
});
```

### Mapper Tests (Roundtrip Pattern)

```dart
test('should preserve data through fromMap -> toMap -> fromMap', () {
  // Arrange
  final originalMap = {
    'id': 'OS-RT-001',
    'status': 'EM_ANDAMENTO',
    // ... full map
  };

  // Act
  final entity = OrderMapper.fromMap(originalMap, 'doc-rt-001');
  final convertedMap = OrderMapper.toMap(entity);
  final roundtrippedEntity = OrderMapper.fromMap(convertedMap, 'doc-rt-001');

  // Assert
  expect(roundtrippedEntity.id.value, equals('OS-RT-001'));
  expect(roundtrippedEntity.status, equals(OrderStatus.emAndamento));
});
```

### Use Case Tests (with Mocktail)

```dart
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
}
```

### Service Tests (Firebase)

```dart
test('updateStatus saves new status and creates audit log', () async {
  // Arrange - create an order manually
  final col = await FirestoreHelper.companyCollection('serviceOrders');
  final docRef = col.doc('order2');
  await docRef.set({
    'status': 'ABERTA',
    'prioridade': 'MEDIA',
    'tipo': 'CORRETIVA',
    'checklistInstanciado': [],
  });

  // Act
  await FirestoreOrderService.updateStatus(
    id: 'order2',
    status: 'EM_ANDAMENTO',
    previousStatus: 'ABERTA',
  );

  // Assert Order update
  final doc = await docRef.get();
  final data = doc.data() as Map<String, dynamic>;
  expect(data['status'], 'EM_ANDAMENTO');

  // Assert Audit Log
  final events = await FirestoreOrderService.getEvents('order2');
  expect(events.length, 1);
  expect(events.first.type, OrderEventType.statusChanged);
});
```

## Integration Tests

**Location:** `integration_test/` directory

**Pattern:**

```dart
import 'package:integration_test/integration_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/main.dart' as app;
import 'package:flutter/material.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('E2E: Boot do app e verificação de UI inicial', (
    WidgetTester tester,
  ) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.byType(MaterialApp), findsOneWidget);
    debugPrint("E2E Boot test passed!");
  });
}
```

**Run Integration Tests:**
```bash
flutter test integration_test/app_flow_test.dart
```

## Coverage

**Generate Coverage:**
```bash
flutter test --coverage
```

**View Coverage Report:**
```bash
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## Test Data Factories

**Pattern:** Helper functions for creating test data

```dart
MockOrderEntity _createMockOrder(String id) {
  final order = MockOrderEntity();
  when(() => order.id).thenReturn(OrderId(id));
  return order;
}

String _callGenerateHash(FirestoreRouteRepository repo, List<OrderEntity> orders) {
  final ids = orders.map((o) => o.id.value).toList()..sort();
  return ids.join('_');
}
```

## Assertions

**Common Matchers:**
- `equals()` - Exact equality
- `isTrue` / `isFalse` - Boolean checks
- `isA<T>()` - Type checking
- `throwsA(isA<T>())` - Exception checking
- `isNull` / `isNotNull` - Null checks
- `contains()` - Collection/string contains
- `isEmpty` / `isNotEmpty` - Empty checks

---

*Testing analysis: 2026-05-10*