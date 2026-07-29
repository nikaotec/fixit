# Refactoring Feature Landscape

**Domain:** Flutter App Refactoring (SOLID + Clean Architecture + TDD)
**Researched:** 2026-05-06

## Table Stakes

Refactoring tasks that must be completed for a successful migration. Missing these = refactoring is incomplete.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| **Dependency Injection Setup** | Required for testability and clean architecture | Medium | get_it with service locator pattern |
| **Repository Interfaces** | Define contracts between domain and data layers | Medium | Already partially done in `domain/repositories/` |
| **Entity Migration** | Convert legacy models to proper entities | High | Large codebase - 50+ model files |
| **Use Case Classes** | Extract business logic from services | High | Core business logic in Firestore services |
| **Test Infrastructure** | Enable TDD workflow | Low | Basic setup, expand over time |

## Differentiators

Advanced refactoring practices that set the project apart.

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| **Strangler Fig Migration** | Migrate gradually without big-bang rewrite | High | Existing app stays running during refactoring |
| **Contract Tests** | Verify data layer implements domain contracts correctly | Medium | Pacts between layers |
| **Golden Tests** | Detect UI regressions automatically | Medium | For critical screen components |
| **Property-Based Testing** | Test entities with randomized inputs | Low | dart_fast_test or custom generators |

## Anti-Features

Refactoring approaches to explicitly NOT use.

| Anti-Feature | Why Avoid | What to Do Instead |
|--------------|-----------|-------------------|
| **Big-bang rewrite** | Risk of introducing bugs, blocks development | Strangler fig pattern - migrate incrementally |
| **Testing everything at once** | Overwhelms team, low ROI | Prioritize business-critical paths first |
| **Delaying test infrastructure** | No TDD enablement, regression risk | Set up test infra in Phase 1 |
| **Perfect architecture upfront** | Analysis paralysis | Embrace "good enough" with refactor-ready code |

## Refactoring Dependencies

```
DI Setup → Repository Interfaces → Entity Migration → Use Cases → Service Refactor → Provider Refactor → Screen Integration

Test Infrastructure can run in parallel with all phases
```

## MVP Recommendation

Prioritize:
1. **DI Setup** - Foundation for everything else
2. **Test Infrastructure** - Enable TDD from day 1
3. **Repository Interfaces** - Already partially done, complete the set
4. **One Entity Migration** (e.g., Order) - Proof of concept

Defer: Full model migration - Do incrementally after proving the pattern works

## Sources

- [Martin Fowler - Strangler Fig Application](https://martinfowler.com/bliki/StranglerFigApplication.html)
- [Flutter Clean Architecture Example](https://github.com/resocdev/Flutter-Clean-Architecture-Example)
- [SOLID Principles in Dart/Flutter](https://www.voidcanvas.com/solid-principles-in-dart-and-flutter)