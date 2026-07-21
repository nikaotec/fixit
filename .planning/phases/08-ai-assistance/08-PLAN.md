# 08-PLAN.md — AI Assistance Implementation Plan

**Phase:** 8 — AI Assistance
**Date:** 2026-05-09
**Status:** Planning

---

## Overview

Implementar IA local (Ollama) para resumir problemas de clientes e sugerir soluções aos técnicos em campo.

**Requisitos:** IA-01, IA-02, IA-03

---

## Tasks

### Task 1: Create Ollama Service

**Description:** Criar OllamaService para comunicação com Ollama API local

**Files:**
- `frontend/lib/services/ollama_service.dart` (new)

**Steps:**
1. Create `OllamaService` class with HTTP client
2. Implement `generateSummary()` method
3. Implement `generateSuggestions()` method
4. Add error handling for API failures
5. Register in `injection.dart`

**Dependencies:** http package (already in pubspec.yaml)

**Verification:** Unit test for mock API response

---

### Task 2: Create AI Summary Repository

**Description:** Repository para gerenciar resumos IA no Firestore

**Files:**
- `frontend/lib/data/repositories/ai_summary_repository.dart` (new)
- Update `injection.dart` to register repository

**Steps:**
1. Create Firestore collection `ai_summaries`
2. CRUD operations for summaries
3. Sync with local cache for offline

**Verification:** Integration test with Firestore emulator

---

### Task 3: Create AI Suggestion Modal Widget

**Description:** Widget modal para exibir sugestões IA antes do serviço

**Files:**
- `frontend/lib/widgets/ai_suggestion_modal.dart` (new)

**Steps:**
1. Create modal with summary text
2. Add suggestion list with accept/reject buttons
3. Add edit functionality
4. Handle loading/error states

**Dependencies:**
- `OrderProvider` (existing)
- `ClientProvider` (existing)

**Verification:** Widget test with mock data

---

### Task 4: Integrate AI Summary on Order Create

**Description:** Gerar resumo IA automaticamente quando OS é criada

**Files:**
- `frontend/lib/screens/create_service_order_screen.dart` (modify)
- `frontend/lib/providers/order_provider.dart` (modify)

**Steps:**
1. Call OllamaService after order creation
2. Save summary to Firestore + cache
3. Handle async generation
4. Show indicator while generating

**Verification:** Manual test with real order

---

### Task 5: Display AI Modal on Order Details

**Description:** Exibir modal IA quando técnico abre OS

**Files:**
- `frontend/lib/screens/order_details_screen.dart` (modify)

**Steps:**
1. Load cached/fetched summary when opening
2. Show modal before service begins
3. Track accept/reject/edit events

**Verification:** Manual test flow

---

### Task 6: Update Requirements Tracking

**Description:** Atualizar status dos requisitos IA

**Files:**
- `.planning/PROJECT.md` (modify)

**Steps:**
- Mark IA-01, IA-02, IA-03 as in-progress

---

## Dependencies

| Task | Depends On |
|------|------------|
| 2 | 1 |
| 3 | 1 |
| 4 | 1, 2 |
| 5 | 3, 4 |
| 6 | 5 |

---

## Risks

| Risk | Impact | Mitigation |
|------|--------|------------|
| Ollama server unavailable | Medium | Cache last summary, show offline message |
| Slow generation | Low | Show loading indicator, allow skip |
| Invalid API response | Medium | Validate response, fallback to manual |

---

## Success Criteria

- [ ] IA-01: Resumo gerado automaticamente
- [ ] IA-02: Sugestões baseadas no histórico
- [ ] IA-03: Técnico pode aceitar/rejeitar/editar
- [ ] Funciona offline (com cache)
- [ ] testes passam

---

*Plan created: 2026-05-09*