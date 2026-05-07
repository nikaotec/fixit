# Histórico de Conversas - FixIt

## Sessão Atual (2026-04-04)

### Correções de Bugs Realizadas

#### 1. `local_notification_service.dart`
- **Problema**: API do `flutter_local_notifications` 20.x mudou de positional para named parameters
- **Correção**:
  - `initialize(settings)` → `initialize(settings: settings)`
  - `show(id, title, body, details)` → `show(id: id, title: title, body: body, notificationDetails: details)`

#### 2. `google_auth_service.dart`
- **Problema**: API do `google_sign_in` 7.x mudou completamente
- **Correção**:
  - `GoogleSignIn()` → `GoogleSignIn.instance` (singleton)
  - `signIn()` → `authenticate()`
  - `GoogleSignInAuthentication.accessToken` removido → usar apenas `idToken`

#### 3. Warnings corrigidos
- Removido `_lastToken` não utilizado em `checklist_templates_screen.dart`
- Removido variáveis não utilizadas em `order_details_screen.dart`

#### 4. Correções de APIs Deprecadas (2026-04-04)

**a) withOpacity → withValues()**
- 41 ocorrências corrigidas em:
  - `dashboard_screen.dart`
  - `profile/user_profile_screen.dart`
  - `order_details_screen.dart`
  - `checklist_templates_screen.dart`
  - `technician_profile_screen.dart`
  - `technicians_screen.dart`
  - `profile_screen.dart`
  - `notifications_screen.dart`
  - `service_orders_screen.dart`
  - `inventory_screen.dart`
  - `create_checklist_template_screen.dart`
  - `clients_list_screen.dart`

**b) desiredAccuracy/timeLimit → locationSettings**
- Corrigido em:
  - `add_edit_equipment_screen.dart:223-224`
  - `create_client_screen.dart:305-306, 315-316`

**c) Table.fromTextArray → TableHelper.fromTextArray**
- Corrigido em `firestore_execution_service.dart:475`

---

### Funcionalidades Implementadas

#### 1. ExpertScoreService - Sistema de Gamificação
- Corrigido campo de busca: `technicianId` → `responsavelId`
- Implementado sistema de níveis:
  - Novato (0), Aprendiz (10), Técnico (25), Especialista (50), Expert (100), Mestre (200), Lenda (500)
- Adicionado progresso percentual para próximo nível
- Badges dinâmicos por categoria de OS

#### 2. Cloud Functions - Notificações Push
- **onOrderAssigned**: Já existia (notifica técnico quando OS é atribuída)
- **onExecutionFinalized**: Já existia (notifica gestor quando OS é concluída + gera PDF)
- **onPendingOrderReminder**: NOVO - Lembretes automáticos:
  - 2 horas antes do vencimento
  - Notificação de OS atrasada (até 24h depois)

#### 3. Modo Offline
- Firestore com cache ilimitado (`cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED`)
- FlutterMapTileCaching configurado para cache de mapas offline

---

### Análise do Projeto

**Nome:** FixIt - Sistema de Ordem de Serviço

**Stack Tecnológico:**
- Frontend: Flutter (cross-platform mobile)
- Backend: Firebase (Firestore, Auth, Storage, Cloud Functions)
- Idioma: Flutter SDK 3.9.2

**Tecnologias Usadas:**
- Flutter 3.9.2 com Dart 3.9.2
- Firebase (Auth, Firestore, Storage, Messaging, Analytics)
- go_router ^17.1.0
- flutter_local_notifications ^20.1.0
- google_sign_in ^7.2.0
- Provider para state management
- flutter_map para mapas

**Estrutura do Projeto:**
```
fixit/
├── frontend/lib/
│   ├── screens/      (26 telas)
│   ├── services/    (26 serviços)
│   ├── models/      (9 modelos)
│   ├── providers/
│   ├── widgets/
│   └── theme/
├── functions/        (Cloud Functions Node.js)
└── design-system/
```

**Warnings restantes (info-level):**
- Unnecessary underscores (`__` em separatorBuilders)
- Print statements (uso em debug)
- use_build_context_synchronously (alguns contextos async)
- use_null_aware_elements (padrão null check)

---

*Este arquivo será atualizado conforme novas sessões de trabalho.*
