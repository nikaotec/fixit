# Phase 1: Foundation — Context

**Phase:** 1
**Project:** FixIt Flutter App Refactoring
**Created:** 2026-05-06

---

## Decisions Made

| Decision | Rationale | Status |
|----------|-----------|--------|
| **DI: get_it** | Service locator pattern (not injectable) — lower migration cost | Locked |
| **Testing: mocktail** | No code generation — simpler CI | Locked |
| **Failure Pattern: Either<Failure, T>** | Functional error handling across layers | Locked |
| **Migration: strangler fig** | Incremental migration — no big-bang refactor | Locked |

---

## Prior Context (from STATE.md)

- **Core Value:** Service order management for maintenance companies
- **Platform:** Flutter
- **Stack:** Firebase, Provider, GoRouter
- **DI:** get_it

---

## Phase 1 Requirements

### FOUND-01: DI Setup with get_it
- get_it instance configured in lib/core/di/
- Repositories registered as lazy singletons
- Use cases registered as factories
- Firestore services injectable via DI

### FOUND-02: Test Infrastructure
- Mock library (mocktail) configured
- Test base classes created
- setUp/tearDown patterns established
- Test directory structure defined

### FOUND-03: Legacy Service Facades
- Old services wrapped with facade pattern
- Backward compatibility maintained
- Gradual migration path

### FOUND-04: Failure Handling
- Either<Failure, T> pattern established
- Error types defined
- Error mapping strategy

---

## Known Concerns (from planning)

1. **Firebase Testing:** Need fake_cloud_firestore or mock strategy
2. **Legacy Coexistence:** Facades needed for backward compatibility
3. **Provider Migration:** Thin providers after refactoring
4. **Entity Coverage:** Full list requires model analysis

---

## What's NOT in Scope

- Entity migration (Phase 2)
- Repository implementations (Phase 3)
- Provider refactoring (Phase 4)
- Test coverage (Phase 5)

---

## Downstream Notes

- **Researcher:** Check Flutter get_it best practices, mocktail patterns for Firebase
- **Planner:** Use incremental approach — core DI first, then progressive service registration