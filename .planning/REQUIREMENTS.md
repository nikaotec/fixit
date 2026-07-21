# Requirements: FixIt Flutter App

**Defined:** 2026-05-07
**Core Value:** Field technicians complete service orders efficiently with minimal administrative overhead. Clients trust the service because they can track progress in real-time.

---

## v2.0 Requirements

Requirements for milestone v2.0. Each maps to roadmap phases.

### Route Optimization (ROTA)

- [ ] **ROTA-01**: Técnico pode ver lista de OS atribuídas com localizações no mapa
- [ ] **ROTA-02**: Sistema calcula rota otimizada entre múltiplas OS
- [ ] **ROTA-03**: Rota é atualizada em tempo real quando há mudanças
- [ ] **ROTA-04**: Técnico pode recusar/reordenar OS na rota

### AI Assistance (IA)

- [ ] **IA-01**: IA resume problema do cliente a partir do texto da OS
- [ ] **IA-02**: IA sugere soluções baseadas no histórico de serviços similares
- [ ] **IA-03**: Técnico pode rejeitar/editar sugestões da IA

### Route Optimization (ROTA)

- [x] **ROTA-01**: Técnico pode ver lista de OS atribuídas com localizações no mapa
- [x] **ROTA-02**: Sistema calcula rota otimizada entre múltiplas OS
- [x] **ROTA-03**: Rota é atualizada em tempo real quando há mudanças
- [x] **ROTA-04**: Técnico pode recusar/reordenar OS na rota

### AI Assistance (IA)

- [x] **IA-01**: IA resume problema do cliente a partir do texto da OS
- [x] **IA-02**: IA sugere soluções baseadas no histórico de serviços similares
- [x] **IA-03**: Técnico pode rejeitar/editar sugestões da IA

### Real-time Tracking (TRCK)

- [x] **TRCK-01**: Cliente recebe link para acompanhar OS em tempo real
- [x] **TRCK-02**: Cliente vê ETA atualizado baseado na posição do técnico
- [x] **TRCK-03**: Cliente recebe notificação quando técnico inicia serviço
- [x] **TRCK-04**: Cliente pode ver histórico de status da OS

## v2.1 Requirements (Future)

Deferred to v2.1. Not in current roadmap.

### AI Assistance

- **IA-05**: IA detecta anomalias em equipamentos baseado no histórico
- **IA-06**: IA prediz necessidade de manutenção preventiva

### Real-time Tracking

- **TRCK-05**: Técnico envia mensagens para cliente durante serviço
- **TRCK-06**: Cliente pode reagendar OS diretamente

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Chat em tempo real | Alta complexidade, fora do foco v2 |
| Video call | Não necessário para serviço básico |
| Pagamento no app | Integração com gateway fora do escopo |
| AI suggestions completas | Depende de histórico consolidado (v2.1) |
| Multi-empresa | Firebase functions não permitem multi-tenant |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| ROTA-01 | — | Pending |
| ROTA-02 | — | Pending |
| ROTA-03 | — | Pending |
| ROTA-04 | — | Pending |
| IA-01 | — | Pending |
| IA-02 | — | Pending |
| IA-03 | — | Pending |
| TRCK-01 | — | Pending |
| TRCK-02 | — | Pending |
| TRCK-03 | — | Pending |
| TRCK-04 | — | Pending |

**Coverage:**
- v2.0 requirements: 11 total
- Mapped to phases: 0 ⚠️
- Unmapped: 11

---
*Requirements defined: 2026-05-07*
*Last updated: 2026-05-14 after v2.0 milestone completed*
