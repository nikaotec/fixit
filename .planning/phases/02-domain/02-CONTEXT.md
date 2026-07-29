# Phase 2: Domain Layer — Context

**Phase:** 2
**Project:** FixIt Flutter App Refactoring
**Created:** 2026-05-06

---

## Prior Context (from Phase 1)

- **DI:** get_it (service locator, not injectable) ✓
- **Testing:** mocktail ✓
- **Failure Pattern:** Either<Failure, T> ✓
- **Migration:** strangler fig pattern ✓

---

## Phase 2 Requirements

### DOMN-01: Order Entity Migration
- OrderId value object
- OrderStatus enum with transitions
- OrderEntity immutable with copyWith
- Validation in entity

### DOMN-02: Client Entity Migration
- ClientId value object
- ClientEntity with validation
- TechnicianId value object
- TechnicianEntity with expert score

### DOMN-03: Use Cases for Orders
- GetOrdersUseCase
- GetOrderByIdUseCase
- CreateOrderUseCase
- UpdateOrderUseCase

### DOMN-04: Repository Interfaces
- IOrderRepository interface
- IClientRepository interface
- ITechnicianRepository interface

### DOMN-05: Domain Events
- OrderEventId value object
- OrderEventEntity
- Event timeline use cases

---

## Decisions Made

| Decision | Rationale | Status |
|----------|-----------|--------|
| **Value Objects** | Immutable with validation | Locked |
| **Use Cases** | Return Either<Failure, T> | Locked |
| **Repository** | Interface in domain, implementation in data | Locked |
| **Entities** | Immutable with copyWith | Locked |

---

## Known Questions (Gray Areas)

1. **Entity IDs:** Use ULID or UUID? (ULID recommended for sortability)
2. **Validation:** Inline in entity or separate validator?
3. **Use Case Structure:** Single class per use case or unified handler?

---

## What's NOT in Scope

- Data source implementation (Phase 3)
- Provider refactoring (Phase 4)
- Widget tests (Phase 5)

---

## Downstream Notes

- **Researcher:** Check Order model in lib/models/, entity patterns
- **Planner:** Create entities first, then use cases, then repository interfaces