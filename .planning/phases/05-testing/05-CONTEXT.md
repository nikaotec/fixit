# Phase 5: Testing — Context

**Phase:** 5
**Project:** FixIt Flutter App Refactoring
**Created:** 2026-05-06

---

## Prior Context (from Phases 1-4)

- **Phase 1-4 Complete**: All infrastructure, domain, data, and presentation layers built
- **Issue**: Duplicate OrderEntity classes causing test failures
- **Tests exist**: But have import conflicts

---

## Phase 5 Requirements

### TEST-01: Fix Duplicate Entities
- Consolidate duplicate OrderEntity classes
- Fix imports in use cases
- Update tests to use single entity

### TEST-02: Run and Fix Domain Tests
- GetOrdersUseCase tests
- CreateOrderUseCase tests 
- Entity validation tests

### TEST-03: Provider Tests
- OrderProvider state management tests
- ClientProvider tests

### TEST-04: Fix Test Compilation
- Fix import conflicts
- Update test helpers

### TEST-05: Run Full Test Suite
- All tests pass
- CI-ready

---

## What's NOT in Scope

- New widget tests
- Integration tests

---

## Files Needing Attention

- `lib/domain/entities/order_entity.dart` (duplicate)
- `lib/domain/entities/order/order_entity.dart` 
- Test files in `test/domain/usecases/order/`
- `test/test_utils.dart`