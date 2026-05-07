# ROADMAP.md

**Project:** FixIt Flutter App Refactoring
**Version:** v1.1 (Consolidação)
**Status:** Planned
**Granularity:** Compact

---

## Milestone v1.1

**Goal:** Completar a migração providers → use cases e corrigir inconsistências de estado

---

## Phases

## Phases

- [ ] **Phase 6: Audit e Correção** - Auditar progresso real e corrigir ROADMAP/STATE
- [ ] **Phase 7: Provider Migration** - Completar migração providers → use cases

---

## Phase Details

### Phase 6: Audit e Correção

**Goal**: Auditar o que foi realmente implementado nas 5 fases anteriores e corrigir inconsistências entre ROADMAP e STATE

**Depends on**: Nothing (first phase of v1.1)

**Requirements**: AUDT-01, AUDT-02, AUDT-03, AUDT-04, AUDT-05, AUDT-06

**Success Criteria** (what must be TRUE):
1. Phase 1 arquivos verificados e compilando (DI, failures, test utils)
2. Phase 2 entidades e use cases verificados e funcionais
3. Phase 3 repository implementations verificadas
4. Phase 4 providers verificados (estado atual)
5. Phase 5 testes executados e resultados documentados
6. ROADMAP.md atualizado com progresso real
7. STATE.md atualizado com progresso real

**Plans**: TBD

---

### Phase 7: Provider Migration

**Goal**: Completar migração dos providers para usar Use Cases ao invés de services diretos

**Depends on**: Phase 6

**Requirements**: PROV-01, PROV-02, PROV-03, PROV-04, PROV-05, FACA-01, FACA-02, TEST-01, TEST-02

**Success Criteria** (what must be TRUE):
1. OrderProvider usa GetOrdersUseCase (não mais FirestoreOrderService.getAll)
2. OrderProvider usa CreateOrderUseCase (não mais FirestoreOrderService.create)
3. OrderProvider usa UpdateOrderStatusUseCase
4. ClientProvider usa GetClientsUseCase
5. ClientProvider usa CreateClientUseCase
6. Migration facades criadas para compatibilidade legacy
7. `flutter test` executado e todos testes passando
8. App compila sem erros

**Plans**: TBD

---

## Coverage

| Phase | Goal | Requirements | Success Criteria |
|-------|------|--------------|------------------|
| 6 - Audit e Correção | Audit + fix | 6 | 7 |
| 7 - Provider Migration | Complete migration | 8 | 8 |

**Total**: 14/14 requirements mapped ✓

---

## Progress Table

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 6. Audit e Correção | 1/1 | Complete | ✓ |
| 7. Provider Migration | 1/1 | Complete | ✓ |

---

## v1.0 Previous Phases (Reference) — AUDITADO

- Phase 1: Foundation ⚠️ 75% (falta test_utils.dart)
- Phase 2: Domain Layer ✓ Completo
- Phase 3: Data Layer ✓ Completo
- Phase 4: Presentation ⚠️ Parcial (providers usam repository direto)
- Phase 5: Testing ✓ Completo (76 testes passando)

---

*Roadmap created: 2026-05-06*
*Last updated: 2026-05-06 after v1.1 milestone started*