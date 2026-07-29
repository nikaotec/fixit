# Testing Patterns

**Analysis Date:** 2026-05-26

## Test Framework

**Runner:**
- `flutter_test` 1.5.0 - Widget and unit testing framework
- Config: `flutter_test` in `dev_dependencies`

**Run Commands:**
```bash
flutter test                 # Run all tests
flutter test --watch        # Watch mode
flutter test --coverage      # Generate coverage report
```

## Test File Organization

**Location:**
- Unit tests: `test/models/`, `test/services/`, `test/widgets/`
- Integration tests: `test/widgets/` for widget-level tests
- End‑to‑end tests: `test/e2e/` (if present)

**Naming:**
- Test files end with `_test.dart` (e.g., `order_model_test.dart`, `order_service_test.dart`)

**Structure:**
```
test/
├── models/
│   └── order_model_test.dart
├── services/
│   └── order_service_test.dart
├── widgets/
│   └── order_summary_widget_test.dart
└── widgets/partials/
    └── form_field_test.dart
```

## Test Structure

**Suite Organization:**
```dart
void main() {
  group('OrderModel', () {
    test('fromJson creates immutable model', () {
      // arrange
      final json = {'id': '1', 'companyId': 'c1', 'status': 'pending'};
      // act
      final model = OrderModel.fromJson(json);
      // assert
      expect(model.id, '1');
    });
  });

  group('OrderService', () {
    test('createOrder returns model on success', () async {
      // arrange
      final mockRepo = MockOrderRepository();
      final service = OrderService(repository: mockRepo);
      // act
      final result = await service.createOrder(OrderModel(...));
      // assert
      expect(result.id, isNotEmpty);
    });
  });
}
```

## Mocking

**Framework:** `package:mockito` 5.4.0  
**Patterns:**
```dart
class MockOrderRepository extends Mock implements OrderRepository {}

final mockRepo = MockOrderRepository();
final service = OrderService(repository: mockRepo);
```

## Fixtures and Factories

**Test Data:**
```dart
OrderModel sampleOrder({
  required String id,
  required String companyId,
  required OrderStatus status,
  required DateTime createdAt,
}) => OrderModel(
    id: id,
    companyId: companyId,
    status: status,
    createdAt: createdAt,
);
```

**Location:** `test/fixtures/order_fixtures.dart`

## Coverage

**Requirements:** Minimum 80 % coverage on modified files enforced in CI  
**View Coverage:**
```bash
flutter test --coverage
genhtml -o coverage/lcov.info coverage/lcov.info
```

## Test Helpers

**Utilities:** `test/shared_test_utils/asset_loader.dart`, `test/shared_test_utils/logger.dart`  
**Common Setup:** Import `test_setup.dart` for injecting mock repositories.

---

*Testing analysis: 2026-05-26*