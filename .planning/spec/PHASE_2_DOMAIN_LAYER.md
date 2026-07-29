# Phase 2 Specification: Domain Layer

**Project:** FixIt Flutter App Refactoring  
**Phase:** 2 - Domain Layer  
**Version:** 1.0  
**Status:** Draft  

---

## Overview

Phase 2 establishes the domain layer with Clean Architecture principles, complete entity migrations, use cases with business logic, and repository interfaces. This phase builds on the foundation laid in Phase 1 (DI with get_it, failure handling) to provide a complete business logic layer independent of data source implementations.

**Depends on:** Phase 1 (Foundation)  
**Precedes:** Phase 3 (Data Layer)  
**Requirements:** DOMN-01, DOMN-02, DOMN-03, DOMN-04, DOMN-05  

---

## Current State

### Completed from Prior Work

| Component | Location | Status |
|-----------|----------|--------|
| OrderEntity | `lib/domain/entities/order/order_entity.dart` | ✅ Complete |
| OrderId | `lib/domain/value_objects/order_id.dart` | ✅ Complete |
| OrderStatus | `lib/domain/value_objects/order_status.dart` | ✅ Complete |
| OrderRepository interface | `lib/domain/repositories/order_repository.dart` | ✅ Complete |
| DI injection | `lib/core/di/injection.dart` | ✅ Complete |

### OrderEntity Analysis

The existing `OrderEntity` correctly implements:

- Immutable fields with `final` modifiers
- `copyWith()` method for controlled mutations
- `transitionTo()` method enforcing valid status transitions
- Built-in validation via `canTransitionTo()` and `canComplete` getters
- Priority and OrderType enums
- ChecklistItemExecution value object

---

## Phase 2 Implementation

### DOMN-01: Order Entity Migration (COMPLETE)

**Status:** ✅ Already implemented in prior work.

**Implementation Summary:**
- `OrderId`: Generated ID with date prefix (OS-YYMMDD-XXXX)
- `OrderStatus`: 6 states with transition rules
- `OrderEntity`: Immutable with copyWith, validation in entity level

**No further work required.**

---

### DOMN-02: Client Entity Migration

#### ClientId Value Object

**Location:** `lib/domain/value_objects/client_id.dart`

```dart
final class ClientId {
  final String value;
  
  const ClientId(this.value);
  
  factory ClientId.generate() => ClientId(ulid.toString());
  factory ClientId.fromString(String id) => ClientId(id);
  
  bool get isValid => value.isNotEmpty;
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClientId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;
}
```

#### ClientEntity

**Location:** `lib/domain/entities/client/client_entity.dart`

**Migrated from:** `lib/models/order.dart` → `Cliente` class

```dart
class ClientEntity {
  final ClientId id;
  final String name;
  final String? email;
  final ClientType type;
  final String? document;
  final String? phone;
  final Address address;
  final ContactPerson? contactPerson;
  final String? internalNotes;
  final Geolocation? geolocation;
  final bool isActive;
  
  const ClientEntity({
    required this.id,
    required this.name,
    this.email,
    required this.type,
    this.document,
    this.phone,
    required this.address,
    this.contactPerson,
    this.internalNotes,
    this.geolocation,
    this.isActive = true,
  });
  
  // Business validation
  bool get isValid => name.isNotEmpty && id.isValid;
  bool get canHaveOrders => isActive;
  
  ClientEntity copyWith({...});
}
```

#### Value Objects for Client

| Value Object | Purpose |
|--------------|---------|
| `ClientType` | Enum: individual, company, government |
| `Address` | Immutable address with street, city, state, zip, complement |
| `Geolocation` | Lat/lng with validation |
| `ContactPerson` | Name, role, phone for company contacts |

#### TechnicianId Value Object

**Location:** `lib/domain/value_objects/technician_id.dart`

Pattern: Same structure as ClientId, extends with specialty validation.

#### TechnicianEntity

**Location:** `lib/domain/entities/technician/technician_entity.dart`

**Migrated from:** `lib/models/user_profile.dart` → `UserProfileModel`

```dart
class TechnicianEntity {
  final TechnicianId id;
  final String name;
  final String email;
  final String? photoUrl;
  final List<String> specialties;
  final List<String> certifications;
  final ExpertScore expertScore;
  final SubscriptionType subscriptionType;
  final bool isPublic;
  final List<TechnicianId> favoriteTechnicians;
  
  const TechnicianEntity({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.specialties = const [],
    this.certifications = const [],
    required this.expertScore,
    this.subscriptionType = SubscriptionType.free,
    this.isPublic = true,
    this.favoriteTechnicians = const [],
  });
  
  bool get isAvailable => subscriptionType != SubscriptionType.free;
  
  TechnicianEntity copyWith({...});
}
```

#### ExpertScore Value Object

**Location:** `lib/domain/value_objects/expert_score.dart`

```dart
final class ExpertScore {
  final double rating;
  final int totalJobs;
  final int completedOnTime;
  
  const ExpertScore({
    required this.rating,
    this.totalJobs = 0,
    this.completedOnTime = 0,
  });
  
  double get onTimeRate => totalJobs > 0 ? completedOnTime / totalJobs : 0.0;
  
  ExpertScore incrementWithCompletion() => ExpertScore(
    rating: rating,
    totalJobs: totalJobs + 1,
    completedOnTime: completedOnTime + 1,
  );
}
```

---

### DOMN-03: Use Cases for Orders

#### Use Case Base

**Location:** `lib/domain/usecases/usecase.dart`

```dart
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

class NoParams {
  const NoParams();
}
```

#### GetOrdersUseCase

**Location:** `lib/domain/usecases/order/get_orders_usecase.dart`

```dart
class GetOrdersUseCase implements UseCase<List<OrderEntity>, NoParams> {
  final OrderRepository repository;
  
  GetOrdersUseCase(this.repository);
  
  @override
  Future<Either<Failure, List<OrderEntity>>> call(NoParams params) async {
    return repository.getAll();
  }
}
```

#### GetOrderByIdUseCase

**Location:** `lib/domain/usecases/order/get_order_by_id_usecase.dart`

```dart
class GetOrderByIdUseCase implements UseCase<OrderEntity, OrderId> {
  final OrderRepository repository;
  
  GetOrderByIdUseCase(this.repository);
  
  @override
  Future<Either<Failure, OrderEntity>> call(OrderId id) async {
    final result = await repository.getById(id);
    return result.fold(
      (failure) => left(failure),
      (order) => order != null 
          ? right(order) 
          : left(OrderNotFoundFailure(id)),
    );
  }
}
```

#### CreateOrderUseCase

**Location:** `lib/domain/usecases/order/create_order_usecase.dart`

**Business Logic Extracted from:** `lib/services/firestore_order_service.dart`

```dart
class CreateOrderParams {
  final OrderId? id;
  final Priority priority;
  final OrderType orderType;
  final String? problemDescription;
  final ClientId? clientId;
  final EquipmentId? equipmentId;
  final ChecklistId? checklistId;
  final DateTime? scheduledDate;
  final TechnicianId? technicianId;
  final String creatorId;
  
  const CreateOrderParams({
    this.id,
    required this.priority,
    required this.orderType,
    this.problemDescription,
    this.clientId,
    this.equipmentId,
    this.checklistId,
    this.scheduledDate,
    this.technicianId,
    required this.creatorId,
  });
}

class CreateOrderUseCase implements UseCase<OrderEntity, CreateOrderParams> {
  final OrderRepository repository;
  
  CreateOrderUseCase(this.repository);
  
  @override
  Future<Either<Failure, OrderEntity>> call(CreateOrderParams params) async {
    // 1. Validate
    final validationError = _validate(params);
    if (validationError != null) return left(validationError);
    
    // 2. Generate ID if not provided
    final orderId = params.id ?? OrderId.generate();
    final now = DateTime.now();
    
    // 3. Create entity
    final order = OrderEntity(
      id: orderId,
      status: OrderStatus.aberta,
      priority: params.priority,
      orderType: params.orderType,
      problemDescription: params.problemDescription,
      equipmentId: params.equipmentId?.value,
      checklistId: params.checklistId?.value,
      clientId: params.clientId?.value,
      creatorId: params.creatorId,
      technicianId: params.technicianId?.value,
      scheduledDate: params.scheduledDate,
      createdAt: now,
    );
    
    // 4. Persist
    return repository.save(order);
  }
  
  Failure? _validate(CreateOrderParams params) {
    if (params.creatorId.isEmpty) {
      return ValidationFailure('Creator ID is required');
    }
    return null;
  }
}
```

#### UpdateOrderStatusUseCase

**Location:** `lib/domain/usecases/order/update_order_status_usecase.dart`

**Business logic from:** Status transition enforcement in OrderEntity

```dart
class UpdateOrderStatusParams {
  final OrderId orderId;
  final OrderStatus newStatus;
  final String updatedBy;
  
  const UpdateOrderStatusParams({
    required this.orderId,
    required this.newStatus,
    required this.updatedBy,
  });
}

class UpdateOrderStatusUseCase implements UseCase<OrderEntity, UpdateOrderStatusParams> {
  final OrderRepository repository;
  
  UpdateOrderStatusUseCase(this.repository);
  
  @override
  Future<Either<Failure, OrderEntity>> call(UpdateOrderStatusParams params) async {
    // 1. Get existing order
    final orderResult = await repository.getById(params.orderId);
    return orderResult.fold(
      (failure) => left(failure),
      (order) async {
        if (order == null) return left(OrderNotFoundFailure(params.orderId));
        
        // 2. Validate transition
        if (!order.status.canTransitionTo(params.newStatus)) {
          return left(InvalidStatusTransitionFailure(
            order.status,
            params.newStatus,
          ));
        }
        
        // 3. Execute transition
        final updatedOrder = order.transitionTo(params.newStatus);
        
        // 4. Handle completion timestamp
        final orderWithTimestamp = params.newStatus.isFinal
            ? updatedOrder.copyWith(finishedAt: DateTime.now())
            : updatedOrder;
        
        // 5. Persist
        return repository.save(orderWithTimestamp);
      },
    );
  }
}
```

#### StartOrderExecutionUseCase

**Location:** `lib/domain/usecases/order/start_order_execution_usecase.dart`

This extracts business logic from the execution flow screens.

```dart
class StartOrderExecutionParams {
  final OrderId orderId;
  final String technicianId;
  
  const StartOrderExecutionParams({
    required this.orderId,
    required this.technicianId,
  });
}

class StartOrderExecutionUseCase implements UseCase<OrderEntity, StartOrderExecutionParams> {
  final OrderRepository repository;
  
  StartOrderExecutionUseCase(this.repository);
  
  @override
  Future<Either<Failure, OrderEntity>> call(StartOrderExecutionParams params) async {
    final orderResult = await repository.getById(params.orderId);
    return orderResult.fold(
      (failure) => left(failure),
      (order) async {
        if (order == null) return left(OrderNotFoundFailure(params.orderId));
        
        // Validation: order must be assignable or already in progress
        if (!order.canStart) {
          return left(InvalidStatusTransitionFailure(
            order.status,
            OrderStatus.emAndamento,
          ));
        }
        
        final updatedOrder = order.copyWith(
          status: OrderStatus.emAndamento,
          executionStartAt: DateTime.now(),
          technicianId: params.technicianId,
        );
        
        return repository.save(updatedOrder);
      },
    );
  }
}
```

#### CompleteOrderUseCase

**Location:** `lib/domain/usecases/order/complete_order_usecase.dart`

```dart
class CompleteOrderParams {
  final OrderId orderId;
  final String technicianId;
  final List<ChecklistItemExecution> checklistExecution;
  
  const CompleteOrderParams({
    required this.orderId,
    required this.technicianId,
    required this.checklistExecution,
  });
}

class CompleteOrderUseCase implements UseCase<OrderEntity, CompleteOrderParams> {
  final OrderRepository repository;
  
  CompleteOrderUseCase(this.repository);
  
  @override
  Future<Either<Failure, OrderEntity>> call(CompleteOrderParams params) async {
    final orderResult = await repository.getById(params.orderId);
    return orderResult.fold(
      (failure) => left(failure),
      (order) async {
        if (order == null) return left(OrderNotFoundFailure(params.orderId));
        
        // Validation: all required checklist items must be completed
        if (!order.allRequiredItemsCompleted) {
          return left(ValidationFailure(
            'Todos os itens obrigatórios do checklist devem ser concluídos',
          ));
        }
        
        final executionMinutes = order.executionStartAt != null
            ? DateTime.now().difference(order.executionStartAt!).inMinutes
            : null;
        
        final updatedOrder = order.copyWith(
          status: OrderStatus.concluida,
          finishedAt: DateTime.now(),
          checklistExecution: params.checklistExecution,
          executionMinutes: executionMinutes,
        );
        
        return repository.save(updatedOrder);
      },
    );
  }
}
```

---

### DOMN-04: Repository Interfaces

#### ClientRepository Interface

**Location:** `lib/domain/repositories/client_repository.dart`

```dart
abstract class ClientRepository {
  Future<List<ClientEntity>> getAll();
  Future<ClientEntity?> getById(ClientId id);
  Future<ClientEntity> save(ClientEntity client);
  Future<void> delete(ClientId id);
  Stream<List<ClientEntity>> watchAll();
  Stream<ClientEntity?> watchById(ClientId id);
  
  // Query methods
  Future<List<ClientEntity>> getByType(ClientType type);
  Future<List<ClientEntity>> searchByName(String query);
}
```

#### TechnicianRepository Interface

**Location:** `lib/domain/repositories/technician_repository.dart`

```dart
abstract class TechnicianRepository {
  Future<List<TechnicianEntity>> getAll();
  Future<TechnicianEntity?> getById(TechnicianId id);
  Future<TechnicianEntity> save(TechnicianEntity technician);
  Future<void> delete(TechnicianId id);
  Stream<List<TechnicianEntity>> watchAll();
  Stream<TechnicianEntity?> watchById(TechnicianId id);
  
  // Query methods
  Future<List<TechnicianEntity>> getBySpecialty(String specialty);
  Future<List<TechnicianEntity>> getAvailable();
  Future<TechnicianEntity?> getByEmail(String email);
}
```

---

### DOMN-05: Domain Events

#### OrderEventId Value Object

**Location:** `lib/domain/value_objects/order_event_id.dart`

Pattern: Same structure as OrderId.

#### EventType Value Object

**Location:** `lib/domain/value_objects/order_event_type.dart`

```dart
enum EventType {
  created('ORDER_CREATED', 'Ordem criada'),
  statusChanged('STATUS_CHANGED', 'Status alterado'),
  technicianAssigned('TECHNICIAN_ASSIGNED', 'Técnico atribuído'),
  checklistItemUpdated('CHECKLIST_ITEM_UPDATED', 'Item de checklist atualizado'),
  photoUploaded('PHOTO_UPLOADED', 'Foto carregada'),
  executionStarted('EXECUTION_STARTED', 'Execução iniciada'),
  executionCompleted('EXECUTION_COMPLETED', 'Execução concluída');
  
  final String value;
  final String displayName;
  
  const EventType(this.value, this.displayName);
  
  factory EventType.fromString(String value) {
    return EventType.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => EventType.statusChanged,
    );
  }
}
```

#### OrderEventEntity

**Location:** `lib/domain/entities/order_event/order_event_entity.dart`

**Migrated from:** `lib/models/order_event.dart` → `OrderEvent`

```dart
class OrderEventEntity {
  final OrderEventId id;
  final OrderId orderId;
  final EventType type;
  final String userId;
  final DateTime timestamp;
  final Map<String, dynamic>? payload;
  
  const OrderEventEntity({
    required this.id,
    required this.orderId,
    required this.type,
    required this.userId,
    required this.timestamp,
    this.payload,
  });
  
  OrderEventEntity copyWith({...});
}
```

#### OrderEventRepository Interface

**Location:** `lib/domain/repositories/order_event_repository.dart`

```dart
abstract class OrderEventRepository {
  Future<List<OrderEventEntity>> getByOrderId(OrderId orderId);
  Future<List<OrderEventEntity>> getByOrderIdAndType(OrderId orderId, EventType type);
  Future<OrderEventEntity> save(OrderEventEntity event);
  Stream<List<OrderEventEntity>> watchByOrderId(OrderId orderId);
}
```

---

## Domain Exports

### Barrel Files

**Location:** `lib/domain/entities/entities.dart`

```dart
export 'order/order_entity.dart';
export 'client/client_entity.dart';
export 'technician/technician_entity.dart';
export 'order_event/order_event_entity.dart';
```

**Location:** `lib/domain/value_objects/value_objects.dart`

```dart
export 'order_id.dart';
export 'order_status.dart';
export 'client_id.dart';
export 'technician_id.dart';
export 'order_event_id.dart';
export 'event_type.dart';
export 'expert_score.dart';
export 'address.dart';
export 'geolocation.dart';
```

**Location:** `lib/domain/repositories/repositories.dart`

```dart
export 'order_repository.dart';
export 'client_repository.dart';
export 'technician_repository.dart';
export 'order_event_repository.dart';
```

**Location:** `lib/domain/usecases/usecases.dart`

```dart
export 'usecase.dart';
export 'order/get_orders_usecase.dart';
export 'order/get_order_by_id_usecase.dart';
export 'order/create_order_usecase.dart';
export 'order/update_order_status_usecase.dart';
export 'order/start_order_execution_usecase.dart';
export 'order/complete_order_usecase.dart';
```

---

## DI Registration

**Location:** `lib/core/di/injection.dart`

```dart
Future<void> configureDependencies() async {
  // Repositories - singleton (one instance for the app)
  getIt.registerLazySingleton<OrderRepository>(
    () => FirestoreOrderRepository(),
  );
  
  // Use cases - factory (new instance each time)
  getIt.registerFactory(() => GetOrdersUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => GetOrderByIdUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => CreateOrderUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => UpdateOrderStatusUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => StartOrderExecutionUseCase(getIt<OrderRepository>()));
  getIt.registerFactory(() => CompleteOrderUseCase(getIt<OrderRepository>()));
  
  // Client and Technician repositories will be registered here in Phase 3
}
```

---

## Data Flow

### Create Order Flow

```
Presentation Layer
       │
       ▼
CreateOrderScreen (Provider)
       │
       ▼
CreateOrderUseCase ◄─── Params
       │
       ├──► Validation (domain)
       │
       ▼
OrderRepository.save(order)
       │
       ▼
[Phase 3: FirestoreOrderRepository]
```

### Status Update Flow

```
Presentation Layer
       │
       ▼
OrderDetailScreen (Provider)
       │
       ▼
UpdateOrderStatusUseCase ◄─── Params(orderId, newStatus)
       │
       ├──► Get existing order
       │
       ├──► Validate transition (OrderEntity.canTransitionTo)
       │         │
       │         └──► [InvalidStatusTransitionFailure] ──► Error
       │
       ├──► Execute transition (order.transitionTo(newStatus))
       │
       ├──► Add timestamp if final status
       │
       ▼
Repository.save(updatedOrder)
```

---

## Testing Requirements

### Unit Tests

| Use Case | Test Coverage |
|---------|-------------|
| GetOrdersUseCase | Happy path, empty list, repository failure |
| GetOrderByIdUseCase | Found, not found, repository failure |
| CreateOrderUseCase | Valid params, missing required fields |
| UpdateOrderStatusUseCase | Valid transition, invalid transition, order not found |
| CompleteOrderUseCase | All items complete, missing required items |

### Entity Tests

| Entity | Test Coverage |
|--------|-------------|
| OrderEntity | copyWith, transitionTo valid, transitionTo invalid |
| ClientEntity | Validation, copyWith |
| TechnicianEntity | ExpertScore increment |
| ExpertScore | onTimeRate calculation |

### Value Object Tests

| Value Object | Test Coverage |
|-------------|---------------|
| OrderId | Equality, generated format |
| OrderStatus | canTransitionTo all transitions |
| ClientId | Equality |
| ExpertScore | onTimeRate edge cases |

---

## Success Criteria

| Criterion | Verification |
|-----------|-------------|
| 1. OrderEntity validation logic accessible | Import and call `order.canTransitionTo()`, `order.canComplete` from any file |
| 2. Use cases return `Either<Failure, T>` | Instantiate GetOrdersUseCase, verify return type |
| 3. Repository interfaces define contracts | Create mock implementation, verify no Firestore imports in domain |
| 4. Order status transitions enforced | Attempt invalid transition, verify failure |
| 5. Domain events track timeline | Create OrderEventEntity, verify persistence through repository |

---

## Open Questions

1. **QuotationEntity handling:** Quotation appears in REQUIREMENTS DATA-04 (Phase 3), should ClientEntity include quotation references or keep separate?

2. **EquipmentEntity:** Equipment is referenced in OrderEntity but not in DOMN-02. Create EquipmentEntity now or defer to Phase 3 (DATA-05)?

3. **Existing service business logic:** The `FirestoreOrderService` may have business logic beyond CRUD. Should a code review identify extractable logic before Phase 2 completion?

4. **Reactive streams:** OrderRepository includes `watchAll()` and `watchById()`. Should use cases support reactive patterns or stick to request-response?

---

## File Structure

```
lib/domain/
├── entities/
│   ├── entities.dart
│   ├── order/
│   │   └── order_entity.dart          (exists)
│   ├── client/
│   │   ├── client_entity.dart       (NEW)
│   │   └── address.dart           (NEW)
│   ├── technician/
│   │   ├── technician_entity.dart (NEW)
│   │   └── expert_score.dart    (NEW)
│   └── order_event/
│       └── order_event_entity.dart (NEW)
├── value_objects/
│   ├── value_objects.dart
│   ├── order_id.dart               (exists)
│   ├── order_status.dart          (exists)
│   ├── client_id.dart            (NEW)
│   ├── technician_id.dart        (NEW)
│   ├── order_event_id.dart      (NEW)
│   ├── event_type.dart         (NEW)
│   ├── geolocation.dart        (NEW)
│   └── ...
├── repositories/
│   ├── repositories.dart
│   ├── order_repository.dart     (exists)
│   ├── client_repository.dart   (NEW)
│   ├── technician_repository.dart (NEW)
│   └── order_event_repository.dart (NEW)
├── usecases/
│   ├── usecases.dart
│   ├── usecase.dart           (NEW - base class)
│   └── order/
│       ├── get_orders_usecase.dart           (NEW)
│       ├── get_order_by_id_usecase.dart  (NEW)
│       ├── create_order_usecase.dart     (NEW)
│       ├── update_order_status_usecase.dart (NEW)
│       ├── start_order_execution_usecase.dart (NEW)
│       └── complete_order_usecase.dart (NEW)
├── domain.dart                       (NEW - main barrel)
```

---

## Dependencies

### External Packages

| Package | Purpose | Status |
|---------|---------|--------|
| `dartz` | Either type for functional error handling | Already in pubspec |
| `get_it` | DI container | Already in pubspec |
| `equatable` | Value object equality | May add |
| `uuid` or `ulid` | ID generation | Existing via OrderId |

### Internal Dependencies

| Module | Depends On |
|--------|----------|
| domain/entities | domain/value_objects, core/error |
| domain/usecases | domain/entities, domain/repositories, core/error |
| domain/repositories | domain/entities, domain/value_objects |

### Phase Boundary

| Module | Must NOT Depend On |
|--------|-------------------|
| domain/entities | data/, services/ |
| domain/usecases | data/, services/ |
| domain/repositories (interfaces) | data/ |

---

## Implementation Priority

1. **Priority 1 - Core Entities**
   - ClientId, ClientEntity
   - TechnicianId, TechnicianEntity
   - ExpertScore value object

2. **Priority 2 - Repository Interfaces**
   - ClientRepository interface
   - TechnicianRepository interface

3. **Priority 3 - Use Cases (Order)**
   - GetOrdersUseCase
   - CreateOrderUseCase
   - UpdateOrderStatusUseCase

4. **Priority 4 - Domain Events**
   - OrderEventId, EventType
   - OrderEventEntity
   - OrderEventRepository interface

5. **Priority 5 - Remaining Use Cases**
   - StartOrderExecutionUseCase
   - CompleteOrderUseCase

---

## Risks

| Risk | Impact | Mitigation |
|------|-------|-----------|
| Business logic leakage to use cases | Violates Clean Architecture | Review services before extraction |
| Repository changes breaking use cases | Integration failures | Comprehensive interface tests |
| Status transition gaps | Invalid state transitions allowed | Thorough transition matrix tests |
| ID generation collisions | Data integrity issues | ULID vs custom format decision |

---

## Out of Scope

- QuotationEntity (Phase 3, DATA-04)
- EquipmentEntity (Phase 3, DATA-05)
- Repository implementations (Phase 3)
- Firestore data sources (Phase 3)
- Provider integration (Phase 4)