# 08-CONTEXT.md — AI Assistance

**Phase:** 8 — AI Assistance
**Date:** 2026-05-09

---

## Domain

IA para resumir problemas de clientes e sugerir soluções aos técnicos em campo.

---

## Decisions

### IA Model

- **Choice:** Ollama (local)
- **Endpoint:** `http://109.123.240.215:11434/`
- **Rationale:** Sem custos de API cloud, dados ficam locais no servidor

### Timing

- **Choice:** On-create (agendado)
- **Rationale:** Resumo disponível offline quando técnico abre OS; processamento em background

### Histórico

- **Choice:** Firestore + cache local
- **Rationale:** Acesso multi-dispositivo + funcionamento offline

### UX

- **Choice:** Modal
- **Rationale:** Fluxo rápido, técnico vê sugestões antes de iniciar serviço

---

## Requirements (from ROADMAP)

- IA-01: IA resume problema do cliente a partir de texto/áudio
- IA-02: IA sugere soluções baseada no histórico
- IA-03: Técnico pode rejeitar ou editar sugestões da IA

---

## Canonical Refs

- `.planning/ROADMAP.md` — Phase 8 requirements
- `.planning/PROJECT.md` — v2.0 goals

---

## Code Context

**Existing assets to reuse:**
- `SpeechService` — para transcrição de áudio
- `OrderProvider` — acesso a OS
- `ClientProvider` — acesso a dados do cliente
- `get_it` — injeção de dependências

---

## Next Steps

1. `/gsd-plan-phase 8` — Create implementation plan
2. Research: Ollama API integration with Flutter
3. Design prompt template for summarization

---

*Context created: 2026-05-09*