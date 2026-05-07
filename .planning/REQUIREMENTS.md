# REQUIREMENTS.md

**Project:** FixIt Flutter App Refactoring
**Version:** v1.1 (Consolidação)
**Status:** Defining

---

## Milestone v1.1 Goals

Corrigir inconsistências e completar migração providers → use cases.

---

## v1.1 Requirements

### Audit e Consolidação

- [ ] **AUDT-01**: Auditar Phase 1 (Foundation) - verificar arquivos criados e compilação
- [ ] **AUDT-02**: Auditar Phase 2 (Domain Layer) - verificar entidades e use cases
- [ ] **AUDT-03**: Auditar Phase 3 (Data Layer) - verificar repositories implementations
- [ ] **AUDT-04**: Auditar Phase 4 (Presentation) - verificar providers
- [ ] **AUDT-05**: Auditar Phase 5 (Testing) - verificar testes
- [ ] **AUDT-06**: Corrigir inconsistência ROADMAP.md vs STATE.md

### Provider Migration

- [ ] **PROV-01**: Refatorar OrderProvider para usar GetOrdersUseCase
- [ ] **PROV-02**: Refatorar OrderProvider para usar CreateOrderUseCase
- [ ] **PROV-03**: Refatorar OrderProvider para usar UpdateOrderStatusUseCase
- [ ] **PROV-04**: Refatorar ClientProvider para usar GetClientsUseCase
- [ ] **PROV-05**: Refatorar ClientProvider para usar CreateClientUseCase

### Migration Facades

- [ ] **FACA-01**: Criar OrderServiceFacade para compatibilidade legacy
- [ ] **FACA-02**: Criar ClientServiceFacade para compatibilidade legacy

### Testes

- [ ] **TEST-01**: Executar `flutter test` e documentar resultados
- [ ] **TEST-02**: Verificar se 4 testes de use case ainda passam

---

## v2 Requirements

### Provider Migration (Future)
- TechnicianProvider migration
- DashboardProvider migration

### Testes (Future)
- Widget tests para telas críticas
- Integration tests
- Repository tests com mocks

---

## Out of Scope

| Feature | Reason |
|---------|--------|
| Novas funcionalidades | Fora do escopo da refatoração |
| UI/UX changes | Design system fora do escopo |
| Backend changes | Firebase functions não requerem mudanças |

---

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| AUDT-01 | Phase 1 | Pending |
| AUDT-02 | Phase 1 | Pending |
| AUDT-03 | Phase 1 | Pending |
| AUDT-04 | Phase 1 | Pending |
| AUDT-05 | Phase 1 | Pending |
| AUDT-06 | Phase 1 | Pending |
| PROV-01 | Phase 2 | Pending |
| PROV-02 | Phase 2 | Pending |
| PROV-03 | Phase 2 | Pending |
| PROV-04 | Phase 2 | Pending |
| PROV-05 | Phase 2 | Pending |
| FACA-01 | Phase 2 | Pending |
| FACA-02 | Phase 2 | Pending |
| TEST-01 | Phase 3 | Pending |
| TEST-02 | Phase 3 | Pending |

**Coverage:**
- v1.1 requirements: 14 total
- Mapped to phases: 0 (to be determined)
- Unmapped: 0 ✓

---

*Requirements defined: 2026-05-06*
*Last updated: 2026-05-06 after v1.1 milestone started*