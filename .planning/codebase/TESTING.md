---
title: TESTING
date: 2026-05-06
---

# Testing

## Overview

FixIt has unit and integration test coverage for services and models.

---

## Test Structure

```
frontend/
├── test/
│   ├── models/
│   │   └── order_event_test.dart
│   └── services/
│       └── firestore_order_service_test.dart
├── integration_test/
│   └── app_flow_test.dart
└── pubspec.yaml
```

---

## Test Frameworks & Tools

### Dependencies (from `pubspec.yaml`)

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_test` | SDK | Unit testing |
| `integration_test` | SDK | Integration testing |
| `mocktail` | ^1.0.4 | Mocking |
| `fake_cloud_firestore` | ^3.1.0 | Firestore mock |
| `firebase_auth_mocks` | ^0.14.1 | Auth mock |
| `flutter_lints` | ^6.0.0 | Linting |

---

## Unit Tests

### Example: Order Event Test

**File**: `frontend/test/models/order_event_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/models/order_event.dart';

void main() {
  group('OrderEvent', () {
    test('creates from JSON correctly', () {
      final json = {
        'type': 'created',
        'timestamp': '2024-01-01T00:00:00Z',
        'technicianId': 'tech-123',
      };
      final event = OrderEvent.fromJson(json);
      expect(event.type, equals('created'));
    });
  });
}
```

### Example: Service Test

**File**: `frontend/test/services/firestore_order_service_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fixit/services/firestore_order_service.dart';

class MockFirestore extends Mock implements FakeFirebaseFirestore {}

void main() {
  group('FirestoreOrderService', () {
    late FirestoreOrderService service;
    late FakeFirebaseFirestore firestore;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      service = FirestoreOrderService(firestore);
    });

    test('getOrders returns empty list when no orders', () async {
      final orders = await service.getOrders();
      expect(orders, isEmpty);
    });
  });
}
```

---

## Integration Tests

**File**: `frontend/integration_test/app_flow_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fixit/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('App Flow', () {
    testWidgets('login flow works', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();
      // Verify login screen appears
    });
  });
}
```

---

## Running Tests

```bash
# Unit tests
cd frontend
flutter test

# Integration tests
flutter test integration_test/

# Specific test file
flutter test test/models/order_event_test.dart
```

---

## Test Coverage

| Area | Status |
|------|--------|
| Models | Partial (order_event_test.dart exists) |
| Services | Partial (firestore_order_service_test.dart exists) |
| UI/Widgets | Not documented |
| E2E | Basic (app_flow_test.dart) |

---

## Mock Strategy

### Firestore
- `fake_cloud_firestore` — In-memory Firestore for testing
- Set up in test `setUp()` method

### Firebase Auth
- `firebase_auth_mocks` — Mock FirebaseUser

### General
- `mocktail` — Mock classes for any dependency

---

## Best Practices

1. **Name test files**: `<module>_test.dart`
2. **Group tests**: Use `group()` for related tests
3. **Use `setUp()`**: Initialize common test fixtures
4. **Mock external dependencies**: Firestore, Auth, HTTP
5. **Test async methods**: Use `await` and `expect()`