# Architecture

**Analysis Date:** 2026-05-10

## System Overview

This is a Flutter mobile application (FixIt) for field service management - managing service orders, technicians, clients, equipment, and quotations. It follows a **Clean Architecture** pattern with three distinct layers and a presentation layer using Provider for state management.

```text
┌─────────────────────────────────────────────────────────────────┐
│                        Presentation Layer                        │
│   (Screens, Widgets, Providers, GoRouter Navigation)            │
├─────────────────────────────────────────────────────────────────┤
│                         Domain Layer                              │
│   (Entities, Repositories Interfaces, UseCases, Value Objects) │
├─────────────────────────────────────────────────────────────────┤
│                          Data Layer                               │
│   (Repository Implementations, Mappers, Data Models)           │
├─────────────────────────────────────────────────────────────────┤
│                        Core / Shared                              │
│   (DI, Error Handling, Theme, Utilities, Services)              │
└─────────────────────────────────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | Location |
|-----------|----------------|----------|
| `UserProvider` | Authentication state, user profile, company context | `providers/user_provider.dart` |
| `RouteProvider` | Route/map state management | `providers/route_provider.dart` |
| `GoRouter` | Declarative routing with auth guards | `main.dart:77-120` |
| `GetIt` | Dependency injection container | `core/di/injection.dart` |

## Pattern Overview

**Overall:** Clean Architecture with Provider + Repository Pattern

**Key Characteristics:**
- Domain layer contains pure business logic with no Flutter dependencies
- Data layer implements repository interfaces from domain
- Mappers convert between domain entities and Firestore documents
- UseCases encapsulate business operations with Either<Failure, T> returns
- Provider handles UI state management
- GetIt manages dependency injection

## Layers

### Presentation Layer (`lib/screens/`, `lib/widgets/`, `lib/providers/`)

- **Purpose:** UI rendering, user interaction, state management
- **Location:** `frontend/lib/screens/`, `frontend/lib/widgets/`, `frontend/lib/providers/`
- **Contains:** 28 screen files, 16 widget files, 4 providers
- **Depends on:** Domain layer (use cases), Services
- **Used by:** GoRouter navigation

**Key Screens:**
- `dashboard_screen.dart` - Main dashboard with order overview
- `service_orders_screen.dart` - List of service orders
- `create_service_order_screen.dart` - Order creation flow
- `execution_flow_screen.dart` - Field execution workflow
- `checklist_screen.dart` - Checklist completion interface
- `route_screen.dart` - Map-based route visualization

### Domain Layer (`lib/domain/`)

- **Purpose:** Business rules, entities, use cases, repository interfaces
- **Location:** `frontend/lib/domain/`
- **Contains:** Entities, Repository interfaces, UseCases, Value Objects
- **Depends on:** Only Dart standard library
- **Used by:** Presentation layer, Data layer

**Key Abstractions:**
- `OrderRepository` - `domain/repositories/order_repository.dart:4`
- `UseCase<Type, Params>` base class - `domain/usecases/usecase.dart:4`
- `OrderEntity` - `domain/entities/order/order_entity.dart:100`
- `OrderId`, `OrderStatus`, `Priority`, `OrderType` value objects

### Data Layer (`lib/data/`)

- **Purpose:** Data persistence, API calls, repository implementations
- **Location:** `frontend/lib/data/`
- **Contains:** Firestore repositories, mappers, data models
- **Depends on:** Domain layer, Firebase SDK
- **Used by:** Domain layer (implements interfaces)

**Key Implementations:**
- `FirestoreOrderRepository` - `data/repositories/firestore_order_repository.dart:11`
- `OrderMapper` - `data/mappers/order_mapper.dart:4`
- Each entity has a corresponding mapper

### Core/Shared Layer (`lib/core/`, `lib/services/`, `lib/theme/`, `lib/utils/`)

- **Purpose:** Cross-cutting concerns, infrastructure
- **Location:** `frontend/lib/core/`, `frontend/lib/services/`
- **Contains:** DI, error handling, theming, utilities

**Services:**
- Firebase: `FirestoreOrderService`, `FirestoreClientService`, etc.
- AI: `OllamaService`, `AIServiceHelper`
- Maps: `GeoJsonService`, `GeocodingService`
- PDF: `PdfGeneratorService`, `QuotationPdfService`
- Auth: `GoogleAuthService`

## Data Flow

### Primary Request Path (Creating an Order)

1. **Screen** → `create_service_order_screen.dart` user input
2. **Provider** → `OrderProvider.createOrder()` state update
3. **UseCase** → `CreateOrderUseCase(params)` business logic
4. **Repository** → `FirestoreOrderRepository.save(entity)` persistence
5. **Mapper** → `OrderMapper.toMap()` converts to Firestore document
6. **Result** → Flow back through layers with `Either<Failure, OrderEntity>`

```dart
// Example flow in CreateOrderUseCase
class CreateOrderUseCase implements UseCase<OrderEntity, OrderParams> {
  Future<Either<Failure, OrderEntity>> call(OrderParams params) async {
    try {
      final entity = OrderEntity(/* ... */);
      final result = await repository.save(entity);
      return Right(result);
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}
```

### Order Execution Flow

1. `execution_flow_screen.dart` - Start execution
2. `execution_review_screen.dart` - Complete checklist items
3. `checklist_screen.dart` - Item-by-item verification
4. `firestore_execution_service.dart` - Persist execution data

## Key Abstractions

### Repository Pattern

```dart
// Domain interface
abstract class OrderRepository {
  Future<List<OrderEntity>> getAll();
  Future<OrderEntity?> getById(OrderId id);
  Future<OrderEntity> save(OrderEntity order);
  Stream<List<OrderEntity>> watchAll();
}

// Data implementation
class FirestoreOrderRepository implements OrderRepository {
  final FirebaseFirestore _firestore;
  // Uses _companyId from FirebaseAuth user
  CollectionReference get _collection =>
      _firestore.collection('companies').doc(_companyId).collection('serviceOrders');
}
```

### UseCase Pattern

```dart
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

class GetOrdersUseCase implements UseCase<List<OrderEntity>, NoParams> {
  final OrderRepository repository;
  Future<Either<Failure, List<OrderEntity>>> call(NoParams params) async {
    // ...
  }
}
```

### Provider Pattern

```dart
// In main.dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => UserProvider()..tryAutoLogin()),
    ChangeNotifierProvider(create: (_) => RouteProvider()),
  ],
)

// Navigation with auth guard
GoRouter(
  refreshListenable: userProvider,
  redirect: (context, state) {
    if (!userProvider.isAuthenticated) {
      return state.uri.toString() == '/login' ? null : '/login';
    }
    return null;
  },
)
```

## Entry Points

### `main.dart`

- **Location:** `frontend/lib/main.dart`
- **Triggers:** App launch
- **Responsibilities:**
  - Firebase initialization
  - Tile caching initialization (FMTCObjectBoxBackend)
  - Environment loading (flutter_dotenv)
  - Provider setup
  - GoRouter configuration
  - Local/push notification initialization

### Firebase Background Handler

- **Location:** `main.dart:28-30`
- **Triggers:** Push notifications when app is terminated

### Background Message Handler

```dart
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}
```

## Architectural Constraints

- **Threading:** Single-threaded Dart isolate, async/await for concurrency
- **Global state:** `GetIt` singleton for DI, `UserProvider` for auth state
- **Firestore structure:** Multi-tenant via `companies/{companyId}/collection` path
- **No domain-layer Flutter imports:** Pure Dart for testability

## Anti-Patterns

### Dual Repository Patterns

**What happens:** Both domain repositories (Clean Architecture) AND service layer coexist
**Why it's wrong:** Creates confusion about data flow, potential inconsistencies
**Do this instead:** Use one pattern consistently - prefer domain repositories with mappers

### Inconsistent UseCase Usage

**What happens:** Some screens use UseCases, others directly call Firestore services
**Why it's wrong:** Breaks clean architecture consistency, harder to test
**Do this instead:** All business operations should go through UseCases
**Files:** `screens/*.dart` calling `FirestoreOrderService` directly instead of `GetOrdersUseCase`

### Mixed Naming Conventions

**What happens:** Some methods use Portuguese (`dataCriacao`) while others use English
**Why it's wrong:** Inconsistent codebase, harder onboarding
**Do this instead:** Standardize on one language (English preferred)

## Error Handling

**Strategy:** Failure-based error handling with Either types

**Patterns:**
- `Either<Failure, T>` returned from all UseCases
- `Failure` subclasses in `core/error/failures.dart`
- `Exception` to `Failure` mapping via `exception_mapper.dart`

```dart
class FirestoreFailure extends Failure {
  const FirestoreFailure([super.message = 'Firestore error occurred']);
}
```

## Cross-Cutting Concerns

**Logging:** `debugPrint()` for development logging

**Validation:** `utils/validators.dart` for input validation

**Authentication:** `UserProvider` manages Firebase Auth state

**Notifications:** `LocalNotificationService`, `PushNotificationService`

**Analytics:** `AnalyticsService` (Firebase Analytics integration)

---

*Architecture analysis: 2026-05-10*