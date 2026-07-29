# Phase 4: Presentation — Context

**Phase:** 4
**Project:** FixIt Flutter App Refactoring
**Created:** 2026-05-06

---

## Prior Context (from Phases 1-3)

- **DI:** get_it with all repositories registered ✓
- **Domain Layer:** Entities, use cases, repository interfaces ✓
- **Data Layer:** Firestore repositories, mappers ✓
- **Current Providers:** Use legacy FirestoreOrderService directly

---

## Phase 4 Requirements

### PRES-01: OrderProvider Migration
- OrderProvider calls GetOrdersUseCase instead of FirestoreOrderService
- Uses repository via get_it
- Returns Either<Failure, List<OrderEntity>>

### PRES-02: Screen Integration
- OrderListScreen displays via provider
- No direct service calls in screens
- Screens use provider state only

### PRES-03: Create Order Validation
- CreateOrderScreen validates via domain entity before save
- Uses OrderEntity validation (problemDescription, status, priority)
- Shows validation errors to user

### PRES-04: ClientProvider Migration
- ClientProvider uses ClientRepository interface
- Inject via get_it
- Uses Either pattern

### PRES-05: Dashboard Metrics
- Dashboard metrics computed from use case results
- No raw Firestore queries in presentation layer
- Uses GetOrdersUseCase, GetClientsUseCase

---

## What's NOT in Scope

- Widget tests (Phase 5)
- Authentication screens
- New UI components

---

## Provider Files to Modify

- `lib/providers/order_provider.dart`
- `lib/providers/client_provider.dart`
- `lib/screens/order_list_screen.dart`
- `lib/screens/create_order_screen.dart`
- `lib/screens/dashboard_screen.dart`