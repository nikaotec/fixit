# Architecture Analysis - FixIt Flutter Codebase

**Analysis Date:** 2026-05-26

## Architecture Overview

FixIt follows a **Clean Architecture** pattern with clear layer separation. The architecture has evolved from a monolithic Java backend to a serverless Firebase-based system.

---

## Architecture Layers

```
┌─────────────────────────────────────────────────────────────┐
│              SCREENS (Views)                                 │
│  - Only UI and navigation logic                             │
│  - No business logic or direct Firebase calls               │
│  - Uses Providers for state, Widgets for composition       │
├─────────────────────────────────────────────────────────────┤
│              PROVIDERS (State)                               │
│  - ChangeNotifier implementations                           │
│  - UserProvider, OrderProvider, ClientProvider              │
│  - Manages state for multiple screens                       │
├─────────────────────────────────────────────────────────────┤
│              USE CASES (Business Logic)                      │
│  - Single responsibility operations                         │
│  - UseCase<T, Params> pattern                               │
│  - Error handling with Either<Failure, T>                   │
├─────────────────────────────────────────────────────────────┤
│              REPOSITORIES (Data Abstraction)                 │
│  - Interface definitions in domain layer                    │
│  - Firestore implementations in data layer                  │
│  - No Firebase SDK in domain layer                          │
├─────────────────────────────────────────────────────────────┤
│              SERVICES (Firebase Integration)                 │
│  - Direct Firebase SDK calls                                │
│  - Firestore, Auth, Storage services                        │
│  - No UI or state management                                │
├─────────────────────────────────────────────────────────────┤
│              MODELS (Entities)                               │
│  - Pure data objects (immutable)                            │
│  - fromMap() / toMap() methods                              │
│  - No business logic                                        │
└─────────────────────────────────────────────────────────────┘
```

---

## Layer Details

### 1. SCREENS Layer

**Location:** `lib/screens/`

**Responsibilities:**
- UI rendering only
- Navigation (push, go, pop)
- User input handling
- State display

**Files:**
- `dashboard_screen.dart` - Main dashboard
- `create_service_order_screen.dart` - Order creation form
- `technicians_screen.dart` - Technician list with search
- `technician_profile_screen.dart` - Technician details
- `order_details_screen.dart` - Order information
- `service_orders_screen.dart` - Order list
- `login_screen.dart`, `registration_screen.dart` - Auth screens

**Key Patterns:**
- `StatefulWidget` for screen state
- `Provider.of(context)` for state access
- `context.go()` for routing
- `context.read<UserProvider>()` for read-only provider access

**Architectural Constraint:**
> ❌ **PROHIBITED:** Direct Firebase SDK calls in screens
> ❌ **PROHIBITED:** Business logic in screen classes

### 2. PROVIDERS Layer

**Location:** `lib/providers/`

**Responsibilities:**
- Global state management
- Authentication state
- User preferences
- Business state (orders, clients, etc.)

**Files:**
- `user_provider.dart` - User authentication and profile
- `order_provider.dart` - Order state management
- `client_provider.dart` - Client data
- `route_provider.dart` - Navigation state

**Key Pattern:**
```dart
class UserProvider with ChangeNotifier {
  // State
  String? _name;
  List<String> _favoriteTechnicianUids = [];
  
  // Getters
  List<String> get favoriteTechnicianUids => _favoriteTechnicianUids;
  
  // Actions
  Future<void> toggleFavoriteTechnician(String technicianUid) async {
    // Update state
    _favoriteTechnicianUids.contains(technicianUid)
      ? _favoriteTechnicianUids.remove(technicianUid)
      : _favoriteTechnicianUids.add(technicianUid);
    
    notifyListeners();
    
    // Update external systems
    await _firestore.collection('users').doc(user.uid).update({
      'favoriteTechnicianUids': _favoriteTechnicianUids,
    });
  }
}
```

**Architectural Constraint:**
> ✅ Providers can use services directly
> ✅ Providers can access Firebase Auth
> ❌ Providers cannot access BuildContext
> ❌ Providers cannot use UI widgets

### 3. USE CASES Layer

**Location:** `lib/domain/usecases/`

**Responsibilities:**
- Business logic implementation
- Single responsibility operations
- Error handling with Either pattern

**Files:**
- `order/` - Order-related use cases
  - `create_order_usecase.dart`
  - `get_orders_usecase.dart`
  - `get_order_by_id_usecase.dart`
  - `update_order_status_usecase.dart`
  - `start_order_execution_usecase.dart`
  - `complete_order_usecase.dart`
- `client/` - Client-related use cases
  - `get_clients_usecase.dart`

**Key Pattern:**
```dart
class UpdateOrderStatusParams {
  final OrderId orderId;
  final OrderStatus newStatus;
  final String? updatedBy;
}

class UpdateOrderStatusUseCase implements UseCase<OrderEntity, UpdateOrderStatusParams> {
  final OrderRepository repository;
  
  @override
  Future<Either<Failure, OrderEntity>> call(UpdateOrderStatusParams params) async {
    try {
      final existingOrder = await repository.getById(params.orderId);
      if (existingOrder == null) {
        return Left(FirestoreFailure('Ordem não encontrada'));
      }
      
      final canTransition = _validateTransition(existingOrder.status, params.newStatus);
      if (!canTransition) {
        return Left(ValidationFailure('Transição inválida'));
      }
      
      final updatedOrder = existingOrder.copyWith(status: params.newStatus);
      return Right(await repository.save(orderWithTimestamp));
    } catch (e) {
      return Left(FirestoreFailure(e.toString()));
    }
  }
}
```

**Architectural Constraint:**
> ✅ Use cases can access repositories
> ✅ Use cases can return Either<Failure, T>
> ❌ Use cases cannot access providers
> ❌ Use cases cannot access services directly (go through repositories)

### 4. REPOSITORIES Layer

**Location:** `lib/domain/repositories/` (interface) + `lib/data/repositories/` (implementation)

**Responsibilities:**
- Data access abstraction
- Firestore integration
- Query building

**Files:**
- `order_repository.dart` - Order data access
- `technician_repository.dart` - Technician data access
- `client_repository.dart` - Client data access
- `equipment_repository.dart` - Equipment data access
- `order_event_repository.dart` - Audit log access

**Implementation Files:**
- `firestore_order_repository.dart`
- `firestore_technician_repository.dart`
- `firestore_client_repository.dart`
- `firestore_equipment_repository.dart`

**Key Pattern:**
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

**Architectural Constraint:**
> ✅ Repositories can access Firebase SDK
> ✅ Repositories can use mappers
> ❌ Repositories cannot access providers
> ❌ Repositories cannot access services directly

### 5. SERVICES Layer

**Location:** `lib/services/`

**Responsibilities:**
- Direct Firebase SDK calls
- External API integration
- Utility functions

**Files:**
- `firestore_order_service.dart` - Order operations
- `firestore_technician_service.dart` - Technician operations
- `firestore_client_service.dart` - Client operations
- `firestore_equipment_service.dart` - Equipment operations
- `google_auth_service.dart` - Google sign-in
- `push_notification_service.dart` - FCM integration
- `pdf_generator_service.dart` - PDF generation
- `storage_service.dart` - Firebase Storage operations

**Key Pattern:**
```dart
class FirestoreTechnicianService {
  static Future<List<Technician>> getAll() async {
    final companyId = await FirestoreHelper.getCompanyId();
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .get();
    return snapshot.docs.map((doc) {
      return Technician.fromMap(doc.data(), doc.id);
    }).toList();
  }
  
  static Future<List<Technician>> search({required String query}) async {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    final allUsers = snapshot.docs
        .map((doc) => Technician.fromMap(doc.data(), doc.id))
        .toList();
    
    final List<Technician> results = allUsers.where((t) {
      return t.name.toLowerCase().contains(q) ||
          (t.email?.toLowerCase().contains(q) ?? false);
    }).toList();
    
    return results;
  }
}
```

**Architectural Constraint:**
> ✅ Services can access Firebase SDK
> ✅ Services can use helpers (FirestoreHelper)
> ❌ Services cannot access providers
> ❌ Services cannot access UI widgets

### 6. MODELS Layer

**Location:** `lib/models/` + `lib/domain/entities/`

**Responsibilities:**
- Data structures
- Immutable objects
- Serialization/deserialization

**Files:**
- `order.dart` - Order, Equipamento, Checklist models
- `technician.dart` - Technician model
- `user_profile.dart` - User profile model
- `order_event.dart` - Audit log event model
- `quotation_model.dart` - Quotation model
- `inventory_item.dart` - Inventory model
- `execution_models.dart` - Execution flow models

**Domain Models:**
- `lib/domain/entities/order/order_entity.dart`
- `lib/domain/entities/technician/technician_entity.dart`
- `lib/domain/entities/client/client_entity.dart`
- `lib/domain/entities/equipment/equipment_entity.dart`
- `lib/domain/entities/quotation/quotation_entity.dart`

**Key Pattern:**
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
  
  TechnicianEntity copyWith({
    TechnicianId? id,
    String? name,
    String? email,
    // ... other parameters
  }) {
    return TechnicianEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      // ... other assignments
    );
  }
}
```

**Architectural Constraint:**
> ✅ Models are immutable (all fields are final)
> ✅ Models have fromMap() and toMap()
> ❌ Models cannot access services
> ❌ Models cannot access Firebase SDK (except Timestamp)

---

## Multi-Tenancy Architecture

**Company Scoping:**
```
/companies/{companyId}/
  ├── serviceOrders/{orderId}/
  │     ├── events/{eventId} (audit log)
  │     └── executions/{executionId}/
  │           ├── items/{itemId}
  │           └── evidences/{evidenceId}
  ├── technicians/{technicianId}
  ├── clients/{clientId}
  ├── equipment/{equipmentId}
  └── checklists/{checklistId}
```

**Implementation:**
```dart
class FirestoreHelper {
  static Future<CollectionReference> companyCollection(String collection) async {
    final companyId = await getCompanyId();
    return FirebaseFirestore.instance
        .collection('companies')
        .doc(companyId)
        .collection(collection);
  }
}
```

**Security Rule:**
```
match /companies/{companyId}/serviceOrders/{orderId} {
  allow read, write: if request.auth.uid == companyId;
}
```

---

## State Management Strategy

### Global State (UserProvider)
- Authentication state
- User profile
- Company context
- Language preferences
- Theme preferences
- Favorite technicians

### Domain State (OrderProvider)
- Order list
- Order creation
- Order status updates

### Local State (StatefulWidget)
- Form inputs
- UI state (loading, error)
- Selection state

**Pattern:**
```dart
// Global - accessed throughout app
Provider.of<UserProvider>(context).name

// Domain - specific to order flow
Provider.of<OrderProvider>(context).orders

// Local - single screen only
class MyScreen extends StatefulWidget {
  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  String _localState = '';
}
```

---

## Navigation Pattern

**Router Configuration:**
```dart
GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => DashboardScreen()),
    GoRoute(path: '/login', builder: (context, state) => LoginScreen()),
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) => EditProfileScreen(
        profile: state.extra as UserProfileModel,
      ),
    ),
  ],
  redirect: (context, state) {
    if (!userProvider.isAuthenticated) {
      return isLoggingIn ? null : '/login';
    }
    return null;
  },
)
```

**Navigation Methods:**
- `context.go(path)` - Navigate to route (updates URL)
- `Navigator.push(context, MaterialPageRoute(...))` - Modal navigation
- `state.extra` - Pass complex objects between screens

---

## Error Handling Pattern

**Failure Types:**
```dart
abstract class Failure {
  final String message;
  const Failure(this.message);
}

class FirestoreFailure extends Failure {
  const FirestoreFailure(String message) : super(message);
}

class ValidationFailure extends Failure {
  const ValidationFailure(String message) : super(message);
}
```

**Usage:**
```dart
final result = await useCase(params);

result.fold(
  (failure) {
    _error = failure.message;
    _showError(failure.message);
  },
  (data) {
    _data = data;
    _showSuccess();
  },
);
```

---

## Data Flow Patterns

### Request Flow (Create Order)

```
1. User fills form in CreateOrderScreen
   ↓
2. User taps "Create Order" button
   ↓
3. CreateOrderScreen calls OrderProvider.createOrder()
   ↓
4. OrderProvider calls CreateOrderUseCase
   ↓
5. CreateOrderUseCase calls OrderRepository.save()
   ↓
6. OrderRepository (FirestoreOrderRepository) writes to Firestore
   ↓
7. Firestore returns success
   ↓
8. Repository returns OrderEntity
   ↓
9. UseCase returns Right(OrderEntity)
   ↓
10. Provider calls loadOrders() to refresh state
   ↓
11. Provider notifyListeners()
   ↓
12. Screen rebuilds with updated order list
```

### Read Flow (Display Orders)

```
1. Screen calls OrderProvider.loadOrders()
   ↓
2. Provider calls GetOrdersUseCase
   ↓
3. UseCase calls OrderRepository.getAll()
   ↓
4. Repository returns Future<List<OrderEntity>>
   ↓
5. UseCase returns Either<Failure, List<OrderEntity>>
   ↓
6. Provider updates state and calls notifyListeners()
   ↓
7. Screen rebuilds with orders
```

### Real-time Flow (Order Updates)

```
1. Screen subscribes to stream in didChangeDependencies()
   ↓
2. Repository returns Stream<OrderEntity?>
   ↓
3. Stream emits updated order
   ↓
4. Screen updates local state
   ↓
5. Screen rebuilds with new data
```

---

## Testing Architecture

### Unit Tests

**Use Cases:**
```dart
test('should return failure when order not found', () async {
  final mockRepo = MockOrderRepository();
  when(mockRepo.getById(any)).thenAnswer((_) async => null);
  
  final useCase = UpdateOrderStatusUseCase(mockRepo);
  final result = await useCase(params);
  
  expect(result, isLeft);
  expect(result.left.message, 'Ordem não encontrada');
});
```

**Repositories:**
```dart
test('should return technician by email', () async {
  final mockFirestore = MockFirebaseFirestore();
  final repo = FirestoreTechnicianRepository(firestore: mockFirestore);
  
  final result = await repo.getByEmail('test@example.com');
  
  expect(result, isNotNull);
  expect(result!.email, 'test@example.com');
});
```

### Widget Tests

```dart
testWidgets('displays technician name', (tester) async {
  final tech = Technician(id: '1', name: 'John Doe', role: 'Tech');
  
  await tester.pumpWidget(
    MaterialApp(
      home: TechniciansScreen(),
    ),
  );
  
  // Test logic
});
```

### Integration Tests

**File:** `integration_test/app_flow_test.dart`

Tests complete user flows:
- Login flow
- Create order flow
- Technician assignment flow

---

## Architectural Violations Found

### Current Issues

1. **FirestoreTechnicianService.search()** queries global `users` collection without company scoping
   - **Impact:** May expose users from other companies
   - **Fix:** Add `where('companyId', isEqualTo: companyId)` filter

2. **Technician model has mutable `isFavorite` field**
   - **Impact:** Violates immutability principle
   - **Fix:** Remove from model, use provider's `favoriteTechnicianUids`

3. **Some screens access services directly**
   - **Example:** `TechniciansScreen` uses `FirestoreTechnicianService` directly
   - **Impact:** Bypasses use case layer
   - **Fix:** Create use cases for technician operations

### Recommendations

1. **Add use case layer** for technician operations
2. **Add company scoping** to all global queries
3. **Extract technician search** to use case
4. **Remove mutable fields** from models

---

## Dependency Injection

**Location:** `lib/core/di/injection.dart`

**Pattern:**
```dart
final getIt = GetIt.instance;

void setupDependencies() {
  // Repositories
  getIt.registerFactory(() => FirestoreOrderRepository());
  getIt.registerFactory(() => FirestoreTechnicianRepository());
  getIt.registerFactory(() => FirestoreClientRepository());
  
  // Use Cases
  getIt.registerFactory(() => GetOrdersUseCase(getIt()));
  getIt.registerFactory(() => CreateOrderUseCase(getIt()));
  getIt.registerFactory(() => UpdateOrderStatusUseCase(getIt()));
}
```

**Usage:**
```dart
final useCase = getIt<GetOrdersUseCase>();
final result = await useCase(NoParams());
```

---

## Summary

**Architecture Strengths:**
- Clear separation of concerns
- Immutable models
- Use case pattern for business logic
- Either pattern for error handling
- Multi-tenancy with company scoping

**Areas for Improvement:**
- Inconsistent use case layer (technicians missing)
- Some screens access services directly
- Global queries without company scoping
- Mutable fields in models

**Adherence to ARCHITECTURE_RULES.md:**
- ✅ Layer separation mostly maintained
- ✅ No Firebase SDK in screens
- ✅ Immutable models
- ⚠️ Use case layer incomplete
- ⚠️ Company scoping in services needs review
