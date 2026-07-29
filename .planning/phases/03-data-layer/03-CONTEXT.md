# Phase 3: Data Layer — Context

**Phase:** 3
**Project:** FixIt Flutter App Refactoring
**Created:** 2026-05-06

---

## Prior Context (from Phases 1-2)

- **DI:** get_it (service locator) ✓
- **Testing:** mocktail ✓
- **Failure Pattern:** Either<Failure, T> ✓
- **Entities:** OrderId, ClientId, TechnicianId with ULID ✓
- **Use Cases:** Return Either<Failure, T> ✓
- **Repository Interfaces:** Defined in domain layer ✓

---

## Phase 3 Requirements

### DATA-01: Firestore Data Source
- OrderFirestoreDataSource with CRUD
- Collection mappings

### DATA-02: Order Repository Implementation
- Implements IOrderRepository from domain
- Entity ↔ DTO mapping
- Firestore integration

### DATA-03: Client Repository Implementation
- Implements IClientRepository
- Client/Technician CRUD

### DATA-04: Quotation Entity & Repository
- QuotationEntity
- Quotation repository

### DATA-05: Equipment & Checklist Data
- Equipment data source
- Checklist data source

---

## Decisions Made

| Decision | Rationale | Status |
|----------|-----------|--------|
| **Firestore:** Use cloud_firestore package | Already in project | Locked |
| **DTOs:** Entity ↔ Map for Firestore | No external mapper | Locked |
| **Collection:** 'orders' for Order | Matches existing | Locked |
| **Offline:** Enable Firestore offline | User requirement | Pending |

---

## What's NOT in Scope

- Provider refactoring (Phase 4)
- Widget tests (Phase 5)
- Authentication (existing)

---

## Downstream Notes

- **Planner:** Implement IOrderRepository from domain interface
- **DI:** Register in get_it after implementation
- **Tests:** Use fake_cloud_firestore (already in pubspec)