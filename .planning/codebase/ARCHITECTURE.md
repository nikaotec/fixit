<!-- refreshed: 2026-05-26 -->
# Architecture

**Analysis Date:** 2026-05-26

## System Overview

```text
┌───────────────────────────────────────────────────────┐
│        Service‑Order Management Platform (Multi‑tenant) │
├───────────────┬───────────────────┬───────────────────┤
│   Core Layer  │   Feature Layer   │   Presentation    │
│  (`lib/core/`)│  (`lib/features/`) │ (`lib/screens/`)   │
└───────────────┴───────────────────┴───────────────────┘
         │                  │                     │
         ▼                  ▼                     ▼
┌─────────────────────────────────────────────────────────────┐
│                State Management (Provider)                  │
│                (`lib/providers/`)                           │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│                  Data Access Layer                          │
│                (`lib/data/`)                               │
└─────────────────────────────────────────────────────────────┘
                ▲   │   │   ▲
                │   │   │   │
                │   │   └─────┘
                │   └───── Data Models (`lib/models/`)
                └───── Services (`lib/services/`)
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| `core` | Shared utilities, constants, error handling | `lib/core/` |
| `data` | Firestore data sources, repository implementations | `lib/data/` |
| `models` | Immutable domain models, Freezed generated | `lib/models/` |
| `providers` | Provider scoped state containers | `lib/providers/` |
| `services` | Business logic, data source abstraction | `lib/services/` |
| `features` | Feature modules (order, client, billing) | `lib/features/` |
| `screens` | UI screens implementing go_router routes | `lib/screens/` |
| `widgets` | Reusable UI components (cobalt themed) | `lib/widgets/` |

## Pattern Overview

**Overall:** Clean Architecture with Provider state management

**Key Characteristics:**
- Multi‑tenant isolation enforced via `companyId` field in all Firestore queries
- Immutable domain models generated with Freezed
- Provider scoped state containers for each feature
- Dependency injection via Provider
- UI completely decoupled from business logic via repository pattern

## Layers

**Core Layer:**
- Purpose: Shared constants, custom exceptions, extensions
- Location: `lib/core/`
- Contains: `core/` subpackage with utilities, enums, and helpers
- Depends on: None (foundation)
- Used by: All other layers

**Data Layer:**
- Purpose: Abstract data sources and repository implementations
- Location: `lib/data/`
- Contains:
  - `data/` subpackage with `datasources/` (Firebase APIs)
  - `repositories/` (business-facing repository interfaces)
  - `models/` (Freezed domain models)
- Depends on: Firestore SDK
- Used by: Services

**Feature Layer:**
- Purpose: Encapsulate self‑contained business capabilities
- Location: `lib/features/`
- Contains: One subpackage per feature (e.g., `orders/`, `clients/`)
- Depends on: Data Layer interfaces
- Used by: Providers and UI

**Presentation Layer:**
- Purpose: Render UI given state, handle user interactions
- Location: `lib/screens/` (individual screens) and `lib/widgets/` (reusable components)
- Depends on: Providers
- Used by: End users

## Data Flow

### Primary Request Path (Order Creation)

1. UI: `OrderScreen` (`lib/screens/order/create_order.dart`) sends `CreateOrderCommand` to `OrderBloc` (`lib/providers/order_provider.dart`)
2. Provider: Calls `OrderService.createOrder()` (`lib/services/order_service.dart`)
3. Service: Uses `OrderRepository.create()` (`lib/data/repositories/order_repository_impl.dart`)
4. Repository: Writes document to Firestore with `companyId` scope (`lib/data/datasources/firestore/order_datasource.dart`)
5. Firestore: Stores immutable model generated from `OrderModel` (`lib/models/order.dart`)
6. Service returns success; UI shows confirmation

### Secondary Flow (Analytics Event)

1. Event occurs in UI (e.g., navigation to settings)
2. Provider fires `AnalyticsEvent.logScreenView('settings')`
3. Service queues event with `firebase_analytics` (scoped by tenant)
4. Analytics API receives event

**State Management:**
- Global state stored in `provider` objects (`lib/providers/*`)  
- State objects are immutable and expose `StateNotifier`/`ChangeNotifier`

## Key Abstractions

**OrderModel:**
- Purpose: Immutable representation of an order  
- Examples: `OrderModel(`id`, `companyId`, `items`, `status`, `createdAt`)`  
- Pattern: Freezed immutable class generated via build_runner

**OrderRepository Interface:**
- Purpose: Abstract data access for orders  
- Methods: `Future<OrderModel> createOrder(OrderModel order);`  
- Location: `lib/data/repositories/order_repository.dart`

## Entry Points

**Order Creation Flow:**
- Location: `lib/screens/order/create_order.dart` (triggered by go_router navigation)  
- Triggers: User presses “Create” button  
- Responsibilities: Collect input, validate, dispatch command to provider

**Order Queries:**
- Location: `lib/features/orders/order_query.dart`  
- Triggers: Periodic refresh or UI request  
- Responsibilities: Fetch orders scoped by `companyId`

## Architectural Constraints

- **Threading:** All UI work runs on the Flutter UI thread; synchronous Firestore calls are avoided. Async streams used where appropriate.
- **Global state:** Managed exclusively via `Provider` (`ChangeNotifier`/`StateNotifier`) – no singletons.
- **Circular imports:** Resolved via feature-based layering; core layer never imports feature packages.
- **Testing:** All services accept repository interfaces, enabling mock injection.

## Anti-Patterns

### Service Locator Anti‑Pattern

**What happens:** Directly calling `Firebase.initializeApp()` or repository instantiations throughout UI code.  
**Why it's wrong:** Couples UI to implementation details, makes testing difficult, violates Clean Architecture separation.  
**Do this instead:** Use Provider‑scoped services injected into UI; initialize Firebase once in `main.dart` (`lib/main.dart`).

### Tightly Coupled Repository Implementations

**What happens:** Business logic directly calling `cloud_firestore.FirebaseFirestore.instance` inside service methods.  
**Why it's wrong:** Hard to swap data sources, poor testability, leaks implementation details.  
**Do this instead:** Depend on abstract repository interfaces; concrete `FirestoreOrderRepositoryImpl` provides implementation.

---

*Architecture analysis: 2026-05-26*