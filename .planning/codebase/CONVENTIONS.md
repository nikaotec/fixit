# Coding Conventions

**Analysis Date:** 2026-05-10

## Language & Framework

**Language:** Dart 3.9+
**Framework:** Flutter 3.x

## Linting

**Tool:** `flutter_lints` (via `analysis_options.yaml`)
**Config:** Uses default Flutter lint rules from `package:flutter_lints/flutter.yaml`

```yaml
include: package:flutter_lints/flutter.yaml
```

**Run Analysis:**
```bash
flutter analyze
```

## Naming Patterns

### Files

| Pattern | Example |
|---------|---------|
| snake_case | `order_entity.dart`, `firestore_client_repository.dart` |
| `*_test.dart` suffix for tests | `order_entity_test.dart` |

### Classes & Types

| Pattern | Example |
|---------|---------|
| PascalCase | `OrderEntity`, `FirestoreClientRepository`, `CreateOrderParams` |

### Functions & Variables

| Pattern | Example |
|---------|---------|
| camelCase | `getAll()`, `checklistExecution`, `fakeFirestore` |

### Constants & Enums

| Pattern | Example |
|---------|---------|
| PascalCase for enum values | `OrderStatus.aberta`, `Priority.alta` |
| camelCase for enum properties | `OrderStatus.value`, `OrderStatus.displayName` |

## Directory Structure

```
lib/
├── core/
│   ├── error/
│   │   ├── failures.dart       # Failure classes
│   │   ├── exceptions.dart     # Exception classes
│   │   └── exception_mapper.dart
│   └── di/
│       └── injection.dart      # get_it setup
├── domain/
│   ├── entities/               # Business entities
│   │   └── order/order_entity.dart
│   ├── value_objects/          # Immutable value types
│   │   ├── order_id.dart
│   │   └── order_status.dart
│   ├── usecases/               # Business logic
│   │   └── order/create_order_usecase.dart
│   └── repositories/           # Repository interfaces
│       └── order_repository.dart
├── data/
│   ├── mappers/                # Map between domain and data
│   │   └── order_mapper.dart
│   ├── repositories/           # Repository implementations
│   │   └── firestore_order_repository.dart
│   └── models/                 # Data layer models
└── services/                   # External services
    ├── firestore_order_service.dart
    └── storage_service.dart
```

## Import Organization

**Order:**
1. Dart/Flutter SDK imports
2. Package imports (`package:dartz/dartz.dart`, `package:cloud_firestore/cloud_firestore.dart`)
3. Relative domain imports (`package:fixit/domain/...`)
4. Relative local imports (e.g., `../mappers/...`)

**Example:**
```dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/mappers/order_mapper.dart';
```

**Barrel Files:** Use `domain.dart` and `entities.dart` barrel exports in `lib/domain/`

## Error Handling

### Failure Classes (`lib/core/error/failures.dart`)

```dart
abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error occurred']);
}
```

**Pattern:** Extend `Failure` for each error category. Include custom default messages.

**Available Failures:**
- `ServerFailure`
- `CacheFailure`
- `NetworkFailure`
- `ValidationFailure`
- `AuthFailure`
- `FirestoreFailure`
- `NotFoundFailure`
- `UnauthorizedFailure`
- `PermissionFailure`
- `ServiceUnavailableFailure`
- `UnexpectedFailure`

### Exception Classes (`lib/core/error/exceptions.dart`)

```dart
class ServerException implements Exception {
  final String message;
  const ServerException([this.message = 'Server error']);

  @override
  String toString() => 'ServerException: $message';
}
```

### Result Pattern

**Uses `dartz` package for `Either<Failure, T>` returns:**

```dart
import 'package:dartz/dartz.dart';
import 'package:fixit/core/error/failures.dart';

Future<Either<Failure, OrderEntity>> call(CreateOrderParams params) async {
  try {
    // success path
    return Right(savedOrder);
  } catch (e) {
    return Left(FirestoreFailure(e.toString()));
  }
}
```

## Entity Design

### Domain Entities

**Pattern:** Plain Dart classes with immutable properties

```dart
class OrderEntity {
  final OrderId id;
  final OrderStatus status;
  final Priority priority;
  // ... more fields

  const OrderEntity({
    required this.id,
    required this.status,
    required this.priority,
    // optional fields with defaults
    this.checklistExecution = const [],
  });

  // Computed getters
  bool get canStart => status == OrderStatus.atribuida || status == OrderStatus.emAndamento;

  // Copy method for immutability
  OrderEntity copyWith({
    OrderId? id,
    OrderStatus? status,
  }) {
    return OrderEntity(
      id: id ?? this.id,
      status: status ?? this.status,
    );
  }
}
```

### Value Objects

**Pattern:** Immutable classes with validation and factory constructors

```dart
class OrderId {
  final String value;

  const OrderId(this.value);

  factory OrderId.generate() => OrderId('OS-${DateTime.now().millisecondsSinceEpoch}');

  bool get isValid => value.startsWith('OS-') && value.length > 10;
}
```

### Enums

**Pattern:** Enums with `value`, `displayName`, and `fromString` factory

```dart
enum OrderStatus {
  aberta('ABERTA', 'Aberta', isOpen: true),
  concluida('CONCLUIDA', 'Concluída', isFinal: true);

  final String value;
  final String displayName;
  final bool isOpen;
  final bool isFinal;

  const OrderStatus(this.value, this.displayName, {this.isOpen = false, this.isFinal = false});

  factory OrderStatus.fromString(String value) {
    return OrderStatus.values.firstWhere(
      (s) => s.value == value.toUpperCase(),
      orElse: () => OrderStatus.desconhecido,
    );
  }
}
```

## Repository Pattern

**Interface in `lib/domain/repositories/`:**

```dart
abstract class OrderRepository {
  Future<List<OrderEntity>> getAll();
  Future<OrderEntity> save(OrderEntity order);
  Stream<List<OrderEntity>> watchAll();
}
```

**Implementation in `lib/data/repositories/`:**

```dart
class FirestoreOrderRepository implements OrderRepository {
  final FirebaseFirestore _firestore;

  FirestoreOrderRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<OrderEntity>> getAll() async {
    final snapshot = await _collection.orderBy('dataCriacao', descending: true).get();
    return snapshot.docs
        .map((doc) => OrderMapper.fromMap(doc.data(), doc.id))
        .toList();
  }
}
```

## Use Case Pattern

**Pattern:** Implement `UseCase<Output, Input>` from `dartz`

```dart
class CreateOrderUseCase implements UseCase<OrderEntity, CreateOrderParams> {
  final OrderRepository repository;

  CreateOrderUseCase(this.repository);

  @override
  Future<Either<Failure, OrderEntity>> call(CreateOrderParams params) async {
    // Validate
    final validationError = _validate(params);
    if (validationError != null) return Left(validationError);

    // Execute
    final order = OrderEntity(...);
    final saved = await repository.save(order);
    return Right(saved);
  }

  Failure? _validate(CreateOrderParams params) {
    if (params.creatorId.isEmpty) {
      return const ValidationFailure('ID do criador é obrigatório');
    }
    return null;
  }
}
```

## Dependency Injection

**Tool:** `get_it`

**Setup in `lib/core/di/injection.dart`:**

```dart
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

void setupDependencies() {
  sl.registerLazySingleton<OrderRepository>(() => FirestoreOrderRepository());
}
```

## Service Pattern

**Firebase services include static `initializeForTest()` for test injection:**

```dart
class FirestoreOrderService {
  static FirebaseAuth _auth = FirebaseAuth.instance;

  static void initializeForTest(FirebaseAuth auth) {
    _auth = auth;
  }
}
```

## Comments

**When to Comment:**
- Public API contracts (data contracts, complex business rules)
- Non-obvious decisions or workarounds

**Pattern:** Use `//` for single-line comments, avoid block comments for code explanations

```dart
/// Permite injetar o mock nos testes
static void initializeForTest(FirebaseAuth auth) {
  _auth = auth;
}
```

**Documentation Style:** Use `///` for public API documentation (Dart doc comments)

---

*Convention analysis: 2026-05-10*