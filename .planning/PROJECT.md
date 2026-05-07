# PROJECT.md

**Project Name:** FixIt - Sistema de Ordem de Serviço
**Domain:** Flutter Mobile Application (Service Order Management)
**Refactoring Type:** Architecture Modernization

---

## Current Milestone: v1.1 Consolidação da Refatoração ✓ COMPLETO

**Goal:** Completar a migração providers → use cases e corrigir inconsistências de estado

**Completed:**
1. ✓ Audit profundo das 5 fases (v1.0) - Phase 1-3 OK, Phase 4 parcial, Phase 5 OK
2. ✓ Provider migration - OrderProvider e ClientProvider agora usam Use Cases
3. ✓ ROADMAP/STATE corrigidos
4. ✓ 76 testes passando

---

## Core Value

Production-ready Flutter/Firebase application for managing service orders (ordens de serviço) in maintenance companies. The refactoring transforms the existing flat architecture into Clean Architecture with SOLID principles, adding comprehensive test coverage via TDD.

## Refactoring Goals

| Goal | Description |
|------|-------------|
| **SOLID** | Apply five principles to existing code |
| **Clean Architecture** | Proper layer separation |
| **TDD** | Red-Green-Refactor for new code |
| **Test Coverage** | Unit tests for business logic |

## Scope

**In Scope:**
- Domain layer (entities, value objects, use cases, repository interfaces)
- Data layer (repository implementations, data sources)
- Presentation layer (Provider refactoring to use use cases)
- Test infrastructure (mocks, test utilities)

**Out of Scope:**
- New features (feature work deferred to v2)
- UI/UX changes (design system out of scope)
- Backend refactoring (Firebase functions untouched)
- Cross-platform expansion

## Constraints

- **No big-bang migration**: Incremental strangler fig pattern
- **Maintain feature parity**: Existing functionality preserved
- **Minimal downtime**: Working app at each phase end
- **Backward compatible**: New architecture optional during transition

## Technology Stack

| Category | Technology |
|----------|------------|
| Framework | Flutter 3.x |
| DI | get_it ^8.x |
| State | Provider ^6.x |
| Equality | equatable ^2.x |
| Testing | mocktail, flutter_test |
| Firestore | fake_cloud_firestore ^3.x |

## Confidence

- **Stack**: HIGH - Flutter/Firebase/Provider well-established
- **Architecture**: HIGH - Clean Architecture pattern in existing domain layer
- **Pattern**: HIGH - get_it widely used in Flutter ecosystem

---

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---

*Last updated: 2026-05-06 after v1.1 milestone started*