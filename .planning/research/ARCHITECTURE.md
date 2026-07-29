# Architecture Patterns

**Domain:** Flutter App Refactoring - Clean Architecture
**Researched:** 2026-05-06

## Recommended Architecture

Clean Architecture with three main layers:

```
lib/
├── core/                          # Shared utilities, DI, errors
│   ├── di/                        # Dependency injection setup
│   ├── errors/                    # Failure classes, exceptions
│   └── utils/                     # Shared utilities
├── domain/                        # Business logic (innermost)
│   ├── entities/                  # Business entities (immutable)
│   ├── repositories/              # Repository interfaces (abstractions)
│   ├── value_objects/             # Value objects (ID, Status, etc.)
│   └── use_cases/                 # Business use cases
├── data/                          # Data layer
│   ├── datasources/               # Data sources (Firestore, local)
│   ├── models/                    # Data transfer objects (DTOs)
│   └── repositories/              # Repository implementations
└── presentation/                  # UI layer (outermost)
    ├── providers/                 # State management
    ├── screens/                   # Screen widgets
    └── widgets/                   # Reusable widgets
```

### Component Boundaries

| Component | Responsibility | Communicates With |
|-----------|---------------|-------------------|
| `domain/entities` | Business state, validation | Use cases, presentation (via DTOs) |
| `domain/use_cases` | Business logic orchestration | Entities, repositories (interfaces) |
| `domain/repositories` | Data access contracts | Use cases (interface) |
| `data/datasources` | Firebase/外部 data access | Repository implementations |
| `data/repositories` | Implement repository contracts | Datasources, domain (interface) |
| `presentation/providers` | UI state management | Use cases, screens |
| `presentation/screens` | UI composition | Providers, widgets |

### Data Flow

```
User Action
    ↓
Screen (presentation)
    ↓
Provider (presentation)
    ↓
Use Case (domain)
    ↓
Repository Interface (domain)
    ↓
Repository Implementation (data)
    ↓
Data Source (data - Firestore)
    ↓
Reverse back up the stack
```

## Patterns to Follow

### Pattern 1: Entity with Value Objects

**What:** Entities use value objects for type-safe IDs and enums

**When:** Any entity with identifier or status field

**Example:**
```dart
// Value Object
class OrderId {
  final String value;
  const OrderId(this.value);
}

// Entity using Value Object
class OrderEntity {
  final OrderId id;
  final OrderStatus status;
  // ...
}
```

### Pattern 2: Use Case Class

**What:** Single responsibility business logic in a class

**When:** Any business operation (CRUD, validation, computation)

**Example:**
```dart
class GetOrdersUseCase {
  final OrderRepository _repository;

  GetOrdersUseCase(this._repository);

  Future<Either<Failure, List<OrderEntity>>> call() {
    return _repository.getOrders();
  }
}
```

### Pattern 3: Repository Interface in Domain

**What:** Repository interfaces live in domain, implementations in data layer

**When:** Always - this is the main abstraction boundary

**Example:**
```dart
// Domain layer - interface
abstract class OrderRepository {
  Future<Either<Failure, List<OrderEntity>>> getOrders();
  Future<Either<Failure, OrderEntity>> getOrder(OrderId id);
}

// Data layer - implementation
class FirestoreOrderRepository implements OrderRepository {
  // Firestore-specific implementation
}
```

### Pattern 4: Dependency Injection with get_it

**What:** Service locator pattern for DI

**When:** Any place needing to inject dependencies

**Example:**
```dart
// Setup
final getIt = GetIt.instance;
getIt.registerLazySingleton<OrderRepository>(
  () => FirestoreOrderRepository(),
);
getIt.registerFactory(() => GetOrdersUseCase(getIt()));

// Usage
class OrderProvider extends ChangeNotifier {
  final GetOrdersUseCase _getOrders = getIt();
}
```

## Anti-Patterns to Avoid

### Anti-Pattern 1: Anemic Domain Model

**What:** Entities with only data and no behavior

**Why bad:** Business logic leaks to services or providers

**Instead:** Add behavior to entities (e.g., `order.canTransitionTo()`)

### Anti-Pattern 2: Service as God Class

**What:** Services doing everything (business logic + data access + validation)

**Why bad:** Hard to test, violates Single Responsibility Principle

**Instead:** Extract use cases for business logic, keep services for data access only

### Anti-Pattern 3: Direct Firestore in Screens

**What:** Screens calling Firestore directly

**Why bad:** Ties UI to Firebase, impossible to test UI without Firebase

**Instead:** Use use cases via providers, hide data source behind interfaces

### Anti-Pattern 4: Mutable Models

**What:** Models with setters or non-final fields

**Why bad:** Hard to track state changes, race conditions in async code

**Instead:** Immutable entities with `copyWith` method

## Scalability Considerations

| Concern | At 100 users | At 10K users | At 1M users |
|---------|--------------|--------------|-------------|
| **Data access** | Firestore direct | Repository pattern with caching | Background sync, offline-first |
| **State management** | Provider + use cases | Provider + computed states | Optimistic updates with rollback |
| **Testing** | Unit tests per use case | Integration tests per feature | CI/CD with parallel test suites |

## Sources

- [Clean Architecture - Robert C. Martin](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Flutter Clean Architecture - Resoc Dev](https://github.com/resocdev/Flutter-Clean-Architecture-Example)
- [get_it - Service Locator](https://pub.dev/packages/get_it)
- [Functional Error Handling - Dart](https://www.fresult.com/blog/functional-error-handling-in-dart)