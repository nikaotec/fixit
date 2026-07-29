# CONTEXT.md — Phase 6: Audit e Correção

**Project:** FixIt Flutter App Refactoring
**Phase:** 6 (Audit e Correção)
**Milestone:** v1.1 - Consolidação da Refatoração

---

## Domain

Auditar o progresso real das 5 fases anteriores (v1.0) e corrigir inconsistências entre ROADMAP.md e STATE.md.

---

## Prior Decisions

**From prior phases (v1.0):**
- DI: get_it para service locator
- State Management: Provider retido (mínimo migration)
- Testing: mocktail (sem code generation)
- Architecture: Incremental via strangler fig (sem big-bang)
- Failure Pattern: Either<Failure, T> para error handling

---

## Decisions

### 1. Audit Scope: Profundo

**Decision:** O audit será profundo - verificar não apenas arquivos existem, mas também:
- Compilação: `flutter analyze` sem erros
- Integração real: providers usam use cases (não services diretos)
- Testes: executando e passando

**Rationale:** Phase 4 e 5 mostram "completo" mas há怀疑 de que integração não foi finalizada. Audit superficial não revelaria isso.

---

### 2. Completion Criteria: Sistema Híbrido

| Contexto | Sistema |
|----------|---------|
| Infraestrutura (DI, failures, test utils) | ✓ Feito / ✗ Não feito - se compila, pronto |
| Integração (providers → use cases) | ✓ Completo / ⚠️ Parcial / ✗ Não feito |
| Progresso geral | Percentual (0-100%) |

**Rationale:** Infraestrutura é binária (funciona ou não). Integração tem gradação (quanto do provider migrou).

---

### 3. Correction Strategy

| Problema | Ação |
|----------|------|
| Arquivo não compila | Corrigir agora (Phase 6) |
| Provider não usa use case | Adicionar para Phase 7 |
| Teste quebrando | Corrigir agora (Phase 6) |
| Integração faltando | Documentar + resolver em Phase 7 |

**Quick fixes** (compilar, teste quebrando) → resolver agora  
**Refatoração** (migrar providers) → dokumentar para Phase 7

---

## Audit Checklist

### Phase 1: Foundation
- [ ] `lib/core/di/injection.dart` existe e compila
- [ ] `lib/core/error/failures.dart` existe e compila
- [ ] `lib/core/error/exceptions.dart` existe e compila
- [ ] `test/test_utils.dart` existe

### Phase 2: Domain Layer
- [ ] Entidades em `lib/domain/entities/` (Order, Client, etc.)
- [ ] Use cases em `lib/domain/usecases/` (GetOrdersUseCase, etc.)
- [ ] Repository interfaces em `lib/domain/repositories/`

### Phase 3: Data Layer
- [ ] Repository implementations em `lib/data/`
- [ ] Implementações usam entidades do domain

### Phase 4: Presentation
- [ ] OrderProvider usa GetOrdersUseCase (não FirestoreOrderService.getAll)
- [ ] ClientProvider usa GetClientsUseCase (não FirestoreClientService)
- [ ] Providers usam Either<Failure, T> pattern

### Phase 5: Testing
- [ ] `flutter test` executa sem erros
- [ ] Testes de use cases passando
- [ ] Cobertura documentada

---

## Canonical Refs

- `.planning/PROJECT.md` — Project context
- `.planning/REQUIREMENTS.md` — v1.1 requirements (AUDT-01 a AUDT-06)
- `.planning/ROADMAP.md` — Phase 6 goal and success criteria
- `.planning/STATE.md` — Current milestone state

---

## Deferred Ideas

- **Phase 7: Provider Migration** — O audit vai revelar o que exatamente migrar (PROV-01 a PROV-05)
- **Phase 7: Migration Facades** — Se audit mostrar que legacy services ainda são muito usados

---

*Context created: 2026-05-06*
*Last updated: 2026-05-06 after discuss-phase*