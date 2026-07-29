# Domain Pitfalls

**Domain:** Flutter App Refactoring - SOLID + Clean Architecture + TDD
**Researched:** 2026-05-06

## Critical Pitfalls

Mistakes that cause rewrites or major issues.

### Pitfall 1: Big-Bang Migration

**What goes wrong:** Attempting to migrate the entire codebase at once creates massive PRs, conflicts, and risk.

**Why it happens:** Desire to "finish quickly" or "do it right once"

**Consequences:** 
- Long-running branches with merge conflicts
- Hard to review and test
- Blocks other development
- High risk of regressions

**Prevention:** Use strangler fig pattern - migrate incrementally:
1. Set up new architecture in parallel
2. Create new components in new architecture
3. Redirect one flow at a time
4. Deprecate old components gradually

**Detection:** Watch for PRs with >50 files changed or >1000 lines diff

### Pitfall 2: Anemic Entities (No Behavior)

**What goes wrong:** Creating entities with only data fields but no business logic, essentially recreating the problem with new names.

**Why it happens:** Converting existing models 1:1 without adding behavior

**Consequences:**
- Business logic still in services/providers
- Entities become just data containers
- No SOLID benefit achieved

**Prevention:** Add behavior to entities:
- Validation in constructors/factories
- Computed properties (e.g., `order.canComplete`)
- State transition logic (e.g., `order.transitionTo()`)

**Detection:** If entity has no methods beyond `copyWith`, it's likely anemic

### Pitfall 3: Testing Implementation Instead of Behavior

**What goes wrong:** Writing tests that verify implementation details (method calls, internal state) rather than behavior.

**Why it happens:** Temptation to test "did X call Y?" instead of "does Z happen?"

**Consequences:**
- Fragile tests that break on refactoring
- Tests that don't verify real behavior
- False sense of security

**Prevention:** 
- Test through public interfaces
- Verify outcomes, not method calls
- Use mocks for external dependencies only

**Detection:** Tests that need to be updated when refactoring internal implementation

### Pitfall 4: Circular Dependencies Between Layers

**What goes wrong:** Domain layer importing presentation concerns, or data layer importing domain logic.

**Why it happens:** Unclear layer boundaries, or convenience imports

**Consequences:**
- Architecture violation
- Hard to test - cannot isolate layers
- Coupling prevents independent evolution

**Prevention:** 
- Strict layer discipline
- Use barrel files for controlled exports
- Lint rules to detect cross-layer imports

**Detection:** Use `flutter analyze` and architecture lint rules

## Moderate Pitfalls

### Pitfall 5: Over-Engineering Simple Features

**What goes wrong:** Creating full Clean Architecture for trivial features (e.g., a simple utility function).

**Why it happens:** Rigid adherence to patterns regardless of context

**Consequences:**
- Bloated code for simple needs
- Slow development velocity
- Unnecessary abstraction

**Prevention:** 
- Consider feature complexity before applying patterns
- Simple utilities can remain simple
- Apply full architecture to business-critical features

### Pitfall 6: Forgetting to Migrate Tests

**What goes wrong:** Refactoring code but leaving old tests in place, creating mismatch.

**Why it happens:** Focus on production code only

**Consequences:**
- Tests that don't match new code
- False test failures
- No regression protection for new code

**Prevention:** 
- Write new tests alongside new code
- Delete or update old tests during migration
- Track test coverage during refactoring

## Minor Pitfalls

### Pitfall 7: Inconsistent Entity Style

**What goes wrong:** Some entities use value objects, others use primitives; some have behavior, others don't.

**Why it happens:** Different developers, different times, no style guide

**Prevention:** Create entity style guide, code review for consistency

### Pitfall 8: Hard-to-Mock Dependencies

**What goes wrong:** Services depend on concrete classes (e.g., Firestore directly) making testing difficult.

**Why it happens:** Not using repository interfaces or abstract classes

**Prevention:** Always depend on abstractions, mock at the repository level

## Phase-Specific Warnings

| Phase Topic | Likely Pitfall | Mitigation |
|-------------|---------------|------------|
| Phase 1: DI Setup | Wrong scope (singleton for everything) | Use `factory` for use cases, `singleton` for repositories |
| Phase 2: Domain | Anemic entities | Add behavior from existing services to entities |
| Phase 3: Data | Direct Firestore references | Use repository interface as contract |
| Phase 4: Presentation | Provider holding too much logic | Push logic to use cases, keep providers for state only |
| Phase 5: Tests | Testing implementation | Test behavior through public interfaces |

## Sources

- [Martin Fowler - AntiPatterns](https://martinfowler.com/bliki/)
- [Flutter Architecture Pitfalls - GitHub](https://github.com/flutter/flutter/issues/128385)
- [Testing Best Practices - Google](https://testing.googleblog.com/)