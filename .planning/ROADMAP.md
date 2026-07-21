# ROADMAP.md

**Project:** FixIt Flutter App Refactoring
**Version:** v2.0 (Route, AI & Real-time Tracking)
**Status:** Planning

---

## Milestones

- ✅ **v1.1 Consolidação** — Phases 6-7 (shipped 2026-05-06)
- ✅ **v2.0** — Route optimization, AI, real-time tracking (shipped 2026-05-14)

---

## Phases

### v2.0 (Complete ✓)

- [x] Phase 7: Route Optimization — Route system for multi-OS routes
- [x] Phase 8: AI Assistance — Gemini integration for problem summarization
- [x] Phase 9: Real-time Tracking — ETA tracking for clients

---

## Phase Details

### Phase 7: Route Optimization

**Goal:** Sistema de roteirização para técnicos com múltiplas OS

**Requirements:** ROTA-01, ROTA-02, ROTA-03, ROTA-04

**Success Criteria:**
1. Técnico pode visualizar lista de OS com localizações no mapa
2. Sistema calcula e exibe rota otimizada entre múltiplas OS
3. Rota é recalculada quando técnico inicia uma OS
4. Técnico pode reordenar OS na rota manualmente

**Tech Stack:** flutter_map, OSRM API, latlong2

---

### Phase 8: AI Assistance

**Goal:** IA para resumir problemas e sugerir soluções

**Requirements:** IA-01, IA-02, IA-03

**Success Criteria:**
1. OS texto é resumido por Gemini antes da visita
2. IA sugere soluções baseadas no equipamento/histórico
3. Técnico pode rejeitar ou editar sugestões da IA

**Tech Stack:** google_gemini, speech_to_text (existing)

---

### Phase 9: Real-time Tracking

**Goal:** Cliente acompanha ETA em tempo real

**Requirements:** TRCK-01, TRCK-02, TRCK-03, TRCK-04

**Success Criteria:**
1. Cliente recebe link único para acompanhamento da OS
2. Cliente vê ETA atualizado em tempo real
3. Cliente recebe notificação quando técnico inicia serviço
4. Cliente pode ver histórico de status da OS

**Tech Stack:** Firebase Realtime Database, FCM push notifications

---

## Progress Table

| Phase | Plans | Status | Progress |
|-------|-------|--------|----------|
| 7. Route Optimization | 2/2 | ✅ | 100% |
| 8. AI Assistance | 1/1 | ✅ | 100% |
| 9. Real-time Tracking | 2/2 | ✅ | 100% |

---

## v2.0 Summary

**Milestone:** v2.0 - Route, AI & Real-time Tracking

**Phases:** 3 (7, 8, 9)

**Requirements:** 11 total
- ROTA: 4 (Phase 7)
- IA: 3 (Phase 8)
- TRCK: 4 (Phase 9)

---

*Roadmap created: 2026-05-07*
*Last updated: 2026-05-07*
