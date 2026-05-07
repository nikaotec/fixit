# Research Summary: FixIt Flutter App Refactoring

**Domain:** Flutter Mobile Application (Service Order Management)
**Researched:** 2026-05-06
**Overall confidence:** HIGH

## Executive Summary

The FixIt project is a production-ready Flutter/Firebase application for managing service orders (ordens de serviço) in maintenance companies. The current codebase has a flat structure with services, models, providers, screens, and widgets. A parallel `domain/` layer is emerging with proper entity封装 and value objects, but it's not yet integrated with the main application flow.

The refactoring initiative targets:
1. **SOLID Principles** - Applying the five principles to existing code
2. **Clean Architecture** - Proper layer separation (domain, data, presentation)
3. **TDD Workflow** - Red-Green-Refactor cycle for new code
4. **Unit Tests** - Comprehensive test coverage for business logic

The existing domain layer (`frontend/lib/domain/`) demonstrates the target architecture with proper entities, value objects, and repository interfaces. The main effort involves migrating the legacy `models/`, `services/`, and `providers/` to this cleaner architecture.

## Key Findings

**Stack:** Flutter 3.x + Provider + GoRouter + Firebase (Auth, Firestore, Storage, Messaging, Analytics)

**Architecture Current State:**
- Flat structure in `lib/` (models, services, providers, screens, widgets)
- Emerging domain layer in `lib/domain/` (entities, value objects, repositories)
- Hybrid: both old models (e.g., `Order`) and new entities (e.g., `OrderEntity`) coexist

**Critical Refactoring Areas:**
1. **Models → Entities**: Convert mutable models with business logic to immutable entities with domain logic
2. **Services → Use Cases**: Extract business logic from Firestore services into use case classes
3. **Providers → Notifiers**: Decouple state management from business operations
4. **Dependency Injection**: Introduce proper DI (get_it, injectable) for testability

## Implications for Roadmap

Based on research, suggested phase structure:

1. **Phase 1: Foundation & Infrastructure** - Set up testing infrastructure, dependency injection, and migration tooling
   - Addresses: Test infrastructure, DI foundation
   - Avoids: Testing on legacy code without proper isolation

2. **Phase 2: Domain Layer Completion** - Complete the domain layer with all entities, value objects, and use cases
   - Addresses: Full entity coverage, repository interfaces
   - Avoids: Working without domain boundaries

3. **Phase 3: Data Layer Migration** - Refactor services to implement repository interfaces with proper data sources
   - Addresses: Repository implementations, data source abstraction
   - Avoids: Direct Firestore coupling in use cases

4. **Phase 4: Presentation Layer Refactoring** - Migrate screens and providers to use the new architecture
   - Addresses: UI integration with new architecture
   - Avoids: Big-bang migration

5. **Phase 5: Test Coverage Expansion** - Add comprehensive unit and widget tests
   - Addresses: Test coverage for all layers
   - Avoids: Testing implementation details

**Phase ordering rationale:**
- Foundation first (DI + tests) enables everything else
- Domain layer before data layer (dependencies flow inward)
- Presentation last (depends on both domain and data)

**Research flags for phases:**
- Phase 1: Needs deeper research on Flutter DI patterns (get_it vs injectable vs riverpod)
- Phase 2: Standard patterns, unlikely to need research
- Phase 3: Needs research on mockable Firestore alternatives for testing
- Phase 4: Standard patterns, unlikely to need research
- Phase 5: Needs research on Flutter widget testing best practices

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Flutter, Firebase, Provider, GoRouter well-established |
| Features | HIGH | Domain entities already defined (OrderEntity, OrderId, OrderStatus) |
| Architecture | HIGH | Clean Architecture pattern well-documented in existing domain layer |
| Pitfalls | HIGH | Common Flutter architecture pitfalls well-understood |

## Gaps to Address

- **Testing strategy for Firebase**: Need to evaluate `fake_cloud_firestore` vs mocks vs integration tests
- **Migration approach**: Big-bang vs strangler fig pattern for gradual migration
- **State management**: Current Provider pattern vs alternatives (Riverpod, Bloc) - should maintain or upgrade?
- **CI/CD for tests**: How to run Flutter tests in the existing CI pipeline