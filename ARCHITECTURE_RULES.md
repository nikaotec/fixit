# ARCHITECTURE_RULES.md — Fixit

> **Propósito:** Este arquivo define as regras arquiteturais e de desenvolvimento do app **Fixit**.
> Toda implementação nova ou alteração DEVE seguir estas regras sem exceção.
> Em caso de dúvida, consulte este arquivo antes de escrever qualquer linha de código.

---

## 1. VISÃO GERAL DO PROJETO

**Fixit** é um aplicativo Flutter de **gestão de ordens de serviço** para empresas de manutenção.

- **Plataforma alvo:** Android (primário), iOS (secundário), desktop via Flutter  
- **Backend:** Firebase (Auth, Firestore, Storage, Messaging, Analytics)  
- **SDK Dart mínimo:** `^3.9.2`  
- **Flutter:** Material Design 3 ("useMaterial3: true")

### Domínio de Negócio Central

```
Empresa (Company)
  └── Usuários (ADMIN / TECHNICIAN / CLIENT)
  └── Equipamentos
  └── Clientes
  └── Templates de Checklist
  └── Ordens de Serviço (serviceOrders)
        └── Checklist Instanciado
        └── Eventos / Audit Log (events) — IMUTÁVEL
        └── Execuções (executions)
  └── Cotações (quotations)
  └── Inventário
```

---

## 2. ESTRUTURA DE DIRETÓRIOS (OBRIGATÓRIA)

```
frontend/lib/
├── main.dart              # Ponto de entrada, inicialização Firebase, Router, Providers
├── firebase_options.dart  # Gerado automaticamente — NÃO editar manualmente
├── l10n/                  # Arquivos de localização (.arb)
├── core/                  # Erros, DI, utilitários, constantes
├── data/                 # Camada de dados (DTOs, mapeadores, implementações)
│   ├── mappers/          # Mapeadores de dados (Data <-> Domain)
│   ├── models/           # Modelos DTO (Data Transfer Objects)
│   └── repositories/     # Implementações de repositório
├── domain/               # Camada de domínio (entidades, regras)
│   ├── entities/         # Entidades do domínio (Clean Architecture)
│   ├── repositories/     # Interfaces abstratas de repositório
│   ├── usecases/         # Casos de uso (lógica de negócio)
│   └── value_objects/    # Objetos de valor (OrderId, ClientId, etc)
├── presentation/         # Camada de apresentação (UI)
│   ├── providers/        # Gerenciamento de estado com Provider
│   ├── screens/          # Telas (views)
│   └── widgets/          # Widgets reutilizáveis
├── models/               # Modelos legados (manter para compatibilidade)
├── providers/            # Providers (legado, migrar para presentation/)
├── screens/              # Telas (legado, migrar para presentation/)
├── services/             # Serviços (Firebase, APIs externas)
│   └── services.dart     # Barrel export
├── theme/                # Design System: AppColors, AppTypography, AppTheme
├── utils/                # Funções utilitárias puras
└── widgets/              # Widgets (legado, migrar para presentation/)
```

### Hierarquia de Imports (preferência)

```dart
// 1. Entidades do domínio (preferido)
import 'package:fixit/domain/entities/entities.dart';

// 2. Value Objects
import 'package:fixit/domain/value_objects/value_objects.dart';

// 3. Interfaces de repositório
import 'package:fixit/domain/repositories/repositories.dart';

// 4. Barrel exports
import 'package:fixit/services/services.dart';
import 'package:fixit/models/models.dart';
```

> ❌ **PROIBIDO:** criar subpastas sem aprovação explícita.
> ❌ **PROIBIDO:** colocar lógica de acesso ao Firestore em screens ou widgets.
> ❌ **PROIBIDO:** colocar lógica de UI (build/setState) em services.

---

## 3. ARQUITETURA DE CAMADAS

```
┌──────────────────────────────────────────────┐
│              Screens (Views)                 │  ← Somente UI e navegação
├──────────────────────────────────────────────┤
│           Providers (State)                  │  ← Estado global (UserProvider)
├──────────────────────────────────────────────┤
│             Services (Data)                  │  ← Acesso ao Firebase
├──────────────────────────────────────────────┤
│             Models (Entities)                │  ← Objetos do domínio
└──────────────────────────────────────────────┘
```

### Regras de Responsabilidade por Camada

| Camada     | Pode usar                     | NÃO pode usar                        |
|------------|-------------------------------|--------------------------------------|
| `screens/` | widgets, providers, go_router | services diretamente, Firebase SDK   |
| `providers/`| services, Firebase Auth      | widgets, BuildContext                |
| `services/`| Firebase SDK, models          | Provider, BuildContext, UI widgets   |
| `models/`  | dart:core, cloud_firestore    | Firebase SDK (exceto Timestamp)      |
| `widgets/` | theme, models                 | services diretamente, providers*     |

> *Widgets podem usar `Provider.of` apenas para leitura (listen: false) quando estritamente necessário.

---

## 4. MULTI-TENANCY (REGRA CRÍTICA)

**TODO acesso ao Firestore deve ser scoped pela company do usuário.**

### Padrão Correto

```dart
// ✅ SEMPRE use FirestoreHelper para obter a coleção
final col = await FirestoreHelper.companyCollection('serviceOrders');

// ✅ Path resultante: /companies/{companyId}/serviceOrders
```

### Padrão Proibido

```dart
// ❌ NUNCA acesse coleções raiz diretamente (exceto users/companies/notifications)
final col = FirebaseFirestore.instance.collection('serviceOrders');
```

### Coleções Raiz Permitidas (acesso direto)

| Coleção         | Justificativa                              |
|-----------------|--------------------------------------------|
| `users/{uid}`   | Perfil global do usuário                   |
| `companies/{id}`| Documento da empresa                       |
| `notifications/`| Notificações globais por userId            |

### Hierarquia Firestore

```
/users/{uid}                                   ← Perfil global
/companies/{companyId}/
  ├── serviceOrders/{orderId}/
  │     ├── events/{eventId}                   ← Audit log IMUTÁVEL
  │     └── executions/{executionId}/
  │           ├── items/{itemId}
  │           └── evidences/{evidenceId}
  ├── equipamentos/{id}
  ├── equipment/{id}                            ← alias legado, manter compatibilidade
  ├── checklists/{id}
  ├── clients/{id}
  ├── quotations/{id}
  └── inventory/{id}
```

---

## 5. MODELOS DE DADOS

### Padrão Obrigatório para Todo Model

```dart
class MinhaEntidade {
  // 1. Campos imutáveis (final)
  final String id;

  // 2. Construtor com named parameters
  MinhaEntidade({required this.id});

  // 3. Factory fromMap (Firestore → Dart)
  factory MinhaEntidade.fromMap(Map<String, dynamic> map, String docId) { ... }

  // 4. Método toMap (Dart → Firestore)
  Map<String, dynamic> toMap() { ... }

  // 5. copyWith (para imutabilidade)
  MinhaEntidade copyWith({...}) { ... }
}
```

### Regras para Models

- **Todos os campos são `final`** — modelos são imutáveis
- **Use `_parseTimestamp()`** para converter `Timestamp` → `DateTime`
- **Nunca use `late`** em models
- **Null-safe:** use `??` com defaults sensatos no `fromMap`
- **IDs:** sempre aceitar `docId` como parâmetro separado do `map`

### Models Existentes (NÃO duplicar)

| Model                    | Arquivo                    | Responsabilidade                    |
|--------------------------|----------------------------|-------------------------------------|
| `Order`                  | `models/order.dart`        | Ordem de Serviço principal          |
| `Equipamento`            | `models/order.dart`        | Equipamento aninhado                |
| `Checklist`              | `models/order.dart`        | Template do checklist               |
| `ChecklistItem`          | `models/order.dart`        | Item do template                    |
| `ChecklistItemInstanciado`| `models/order.dart`       | Item com estado de execução         |
| `Cliente`                | `models/order.dart`        | Cliente aninhado                    |
| `UserSummary`            | `models/order.dart`        | Resumo do usuário (criador/resp.)   |
| `UserProfileModel`       | `models/user_profile.dart` | Perfil completo do usuário          |
| `Technician`             | `models/technician.dart`   | Técnico                             |
| `OrderEvent`             | `models/order_event.dart`  | Evento do audit log                 |
| `QuotationModel`         | `models/quotation_model.dart`| Cotação                           |

---

## 6. SERVIÇOS (REGRAS DE IMPLEMENTAÇÃO)

### Padrão de Serviço

```dart
class FirestoreXxxService {
  // Métodos estáticos — sem instância
  static Future<CollectionReference> _collection() =>
      FirestoreHelper.companyCollection('xxxCollection');

  // Leitura: Future para one-shot, Stream para tempo real
  static Future<List<T>> getAll() async { ... }
  static Stream<List<T>> streamAll() async* { ... }
  
  // Escrita: sempre adicionar audit log quando relevante
}
```

### Regras para Serviços

1. **Sempre use `FirestoreHelper.companyCollection()`** para acessar dados da empresa
2. **Streams** para dados que a UI precisa atualizar em tempo real
3. **Futures** para operações one-shot (criar, atualizar, deletar)
4. **Nunca delete documentos** — use campos `ativo: false` ou `deletedAt: Timestamp`
5. **O Audit Log (`events`)** DEVE ser imutável — nunca permitir update/delete nesta subcoleção
6. **IDs de OS** seguem o padrão `OS-AAMMDD-XXXX` (via `_generateShortId()`)

### Serviços Existentes (NÃO duplicar)

| Serviço                         | Responsabilidade                    |
|---------------------------------|-------------------------------------|
| `FirestoreOrderService`         | CRUD de Ordens de Serviço + audit   |
| `FirestoreExecutionService`     | Fluxo de execução de OS             |
| `FirestoreEquipmentService`     | CRUD de equipamentos                |
| `FirestoreClientService`        | CRUD de clientes                    |
| `FirestoreChecklistService`     | Templates de checklist              |
| `FirestoreTechnicianService`    | Busca e gestão de técnicos          |
| `FirestoreProfileService`       | Perfil do usuário                   |
| `FirestoreQuotationService`     | CRUD de cotações                    |
| `FirestoreNotificationService`  | Notificações                        |
| `FirestoreInventoryService`     | Inventário                          |
| `StorageService`                | Upload/download Firebase Storage    |
| `GoogleAuthService`             | Sign-in com Google                  |
| `PdfGeneratorService`           | Geração de PDF de OS                |
| `QuotationPdfService`           | PDF de cotações                     |
| `AnalyticsService`              | Firebase Analytics                  |
| `GeocodingService`              | Geocodificação reversa              |
| `SpeechService`                 | Reconhecimento de voz               |

---

## 7. FLUXO DE ESTADOS DE ORDEM DE SERVIÇO

```
ABERTA ──→ ATRIBUIDA ──→ EM_ANDAMENTO ──→ CONCLUIDA
  │                           │                │
  └──→ CANCELADA              └──→ CANCELADA   └ (imutável)
```

### Regras de Transição

- `ABERTA` → `ATRIBUIDA`: Requer atribuição de técnico (`assignTechnician`)
- `ATRIBUIDA` → `EM_ANDAMENTO`: Técnico inicia execução (registra `dataInicioExecucao`)
- `EM_ANDAMENTO` → `CONCLUIDA`: **Todos os itens obrigatórios** do checklist devem estar `completed: true`
- **Toda transição de status** gera um evento no Audit Log (sub-coleção `events`)
- **Deleção de OS é proibida** nas Firestore Rules (`allow delete: if false`)

### Prioridades de OS

```dart
// Valores válidos para o campo 'prioridade'
const priorities = ['BAIXA', 'MEDIA', 'ALTA', 'CRITICA'];
```

### Tipos de OS

```dart
// Valores válidos para o campo 'tipo'
const orderTypes = ['MANUTENCAO', 'INSPECAO', 'INSTALACAO', 'EMERGENCIA'];
```

---

## 8. CHECKLIST — DEEP CLONE

**Ao criar uma OS, SEMPRE instanciar uma cópia profunda do template.**

```dart
// ✅ Correto: clonar template na criação da OS
final checklistInstanciado = _cloneChecklist(checklistData);
// Resultado: lista com todos os campos + completed: false, fotoUrl: null

// ❌ Proibido: referenciar o template na execução
// A OS deve sempre ter sua PRÓPRIA cópia do checklist
```

### Campos do `ChecklistItemInstanciado`

| Campo         | Tipo       | Regra                                             |
|---------------|------------|---------------------------------------------------|
| `id`          | String     | Mesmo ID do template                              |
| `descricao`   | String     | Cópia do template                                 |
| `obrigatorio` | bool       | Cópia de `critico` do template                   |
| `obrigatorioFoto` | bool   | Se `true`, foto DEVE ser enviada antes de completar |
| `critico`     | bool       | Item bloqueia conclusão da OS se não completado   |
| `completed`   | bool       | Inicia como `false`                               |
| `fotoUrl`     | String?    | URL no Firebase Storage                           |
| `observacao`  | String?    | Observação livre do técnico                       |
| `completedAt` | DateTime?  | Timestamp da conclusão                            |
| `completedBy` | String?    | UID do técnico que concluiu                       |

---

## 9. DESIGN SYSTEM — COBALT ENTERPRISE

**Nunca usar cores hardcoded. SEMPRE usar `AppColors`.**

### Paleta Principal

| Token                    | Valor Hex   | Uso                          |
|--------------------------|-------------|------------------------------|
| `AppColors.primary`      | `#0047AB`   | Cobalt Blue — cor primária   |
| `AppColors.primaryDarkTheme` | `#4D94FF` | Primary no dark mode       |
| `AppColors.success`      | `#2ECC71`   | Concluído / OK               |
| `AppColors.warning`      | `#FFBF00`   | Pendente / Atenção (Amber)   |
| `AppColors.danger`       | `#E74C3C`   | Erro / Cancelado             |
| `AppColors.info`         | `#3498DB`   | Informação                   |

> ❌ **PROIBIDO:** cores purple/violet/roxo em qualquer elemento de UI.
> ❌ **PROIBIDO:** usar `Colors.blue`, `Colors.red` diretamente — sempre usar tokens do `AppColors`.

### Tipografia

```dart
// ✅ Sempre usar AppTypography
AppTypography.headline1  // Títulos grandes
AppTypography.headline2  // Títulos de tela
AppTypography.headline3  // Subtítulos de seção
AppTypography.bodyText   // Corpo de texto
AppTypography.caption    // Texto auxiliar
AppTypography.button     // Labels de botão
AppTypography.badge      // Badges/chips
```

### Bordas e Raios

```dart
// Raios padrão do sistema
BorderRadius.circular(12)  // Card, botão, input
BorderRadius.circular(8)   // Smaller elements
BorderRadius.circular(999) // Chips (pill)
BorderRadius.circular(16)  // Dialog
```

### Temas

- **SEMPRE** usar `Theme.of(context).colorScheme` para cores dinâmicas (light/dark)
- O app suporta **light e dark theme** — nunca usar cores que não tenham variante dark
- `ThemeMode.system` é o padrão — respeitar preferência do sistema

---

## 10. NAVEGAÇÃO (go_router)

### Rotas Registradas

| Path                          | Tela                          |
|-------------------------------|-------------------------------|
| `/`                           | `DashboardScreen`             |
| `/login`                      | `LoginScreen`                 |
| `/quotation-editor/:orderId`  | `QuotationEditorScreen`       |
| `/quotation-preview/:quotationId` | `QuotationPreviewScreen`  |
| `/edit-profile`               | `EditProfileScreen`           |

### Regras de Navegação

1. **Novas rotas** devem ser adicionadas ao `GoRouter` em `main.dart`
2. **Passagem de objetos complexos** usa `state.extra` (não query params)
3. **Autenticação** é verificada no `redirect` do router — não duplicar guards nas telas
4. **Navegação modal/push** (ex: telas internas de fluxo) usa `Navigator.push` diretamente
5. **Nunca** usar `context.go()` dentro de `initState` ou `didChangeDependencies`

---

## 11. GERENCIAMENTO DE ESTADO

### Provider Pattern

```dart
// ✅ Padrão correto de ChangeNotifier
class MeuProvider with ChangeNotifier {
  T? _state;
  T? get state => _state;

  Future<void> carregar() async {
    _state = await MeuService.buscar();
    notifyListeners(); // sempre ao final
  }
}
```

### Regras do UserProvider (NÃO modificar sem análise)

- Único Provider global registrado em `main.dart`
- Gerencia: autenticação, role, companyId, locale, themeMode
- **Roles válidos:** `ADMIN`, `TECHNICIAN` (ou `TECNICO`), `CLIENT` (ou `CLIENTE`)
- **Auto-login:** carrega cache do `SharedPreferences`, depois atualiza do Firestore em background
- **companyId** é criado automaticamente se não existir (self-healing)

### Quando Criar Novo Provider

- O estado precisa sobreviver à troca de tela
- Múltiplas telas precisam acessar o mesmo estado
- Caso contrário: prefira **estado local com `StatefulWidget`**

---

## 12. INTERNACIONALIZAÇÃO (i18n)

### Regras

1. **Toda string visível ao usuário** deve usar `AppLocalizations.of(context)!.chave`
2. **Arquivo base:** `l10n/app_en.arb` (Inglês — obrigatório)
3. **Idiomas suportados:** `en, pt, es, fr, it, de, zh, ko, ja, hi, fil, th`
4. **Para adicionar idioma:** criar `.arb` + adicionar tag em `_supportedLanguageTags` no `UserProvider`
5. **Comentários de código:** sempre em Inglês
6. **Variáveis e nomes de funções:** sempre em Inglês

---

## 13. AUTENTICAÇÃO E AUTORIZAÇÃO

### Fluxo de Auth

```
Login (Email/Senha ou Google)
  → Firebase Auth
  → fetchUserProfile() → Firestore /users/{uid}
  → Se não existe: cria user + company automaticamente (ADMIN por padrão)
  → Armazena em SharedPreferences (cache)
  → PushNotificationService.initialize()
```

### Regras de Acesso por Role

| Operação                    | ADMIN | TECHNICIAN | CLIENT |
|-----------------------------|-------|------------|--------|
| Criar OS                    | ✅    | ❌          | ❌     |
| Visualizar OS               | ✅    | ✅          | ❌     |
| Executar OS (campo)         | ✅    | ✅          | ❌     |
| Gerenciar equipamentos      | ✅    | ❌          | ❌     |
| Gerenciar clientes          | ✅    | ❌          | ❌     |
| Criar templates checklist   | ✅    | ❌          | ❌     |
| Visualizar cotações         | ✅    | ✅          | ✅     |

> As regras de segurança estão em `firestore.rules` — **NUNCA** confiar apenas na UI para autorização.

---

## 14. WIDGETS REUTILIZÁVEIS

**SEMPRE verificar se um widget existente atende antes de criar um novo.**

| Widget                    | Uso                                              |
|---------------------------|--------------------------------------------------|
| `StatusBadge`             | Exibir status de OS com cores semânticas         |
| `ShimmerLoading`          | Loading placeholder em listas                    |
| `OfflineBanner`           | Banner de modo offline                           |
| `MandatoryPhotoWidget`    | Item de checklist com foto obrigatória           |
| `SignaturePadWidget`      | Coleta de assinatura digital                     |
| `EquipmentQrDialog`       | Dialog para escanear/exibir QR de equipamento    |
| `CompanyMapWidget`        | Mapa com localização (flutter_map)               |
| `NeumorphicButton`        | Botão estilo neumórfico                          |
| `NeumorphicContainer`     | Container estilo neumórfico                      |
| `AdaptiveScaffold`        | Scaffold responsivo                              |
| `FloatingWarningCard`     | Card de aviso flutuante                          |
| `DesignSystemWidgets`     | Demonstração do design system                    |

---

## 15. UPLOADS (FIREBASE STORAGE)

```dart
// ✅ Sempre usar StorageService
final url = await StorageService.uploadFile(filePath, destination);

// Paths de storage seguem a hierarquia:
// companies/{companyId}/orders/{orderId}/checklist/{itemId}/{filename}
// companies/{companyId}/orders/{orderId}/evidence/{filename}
// companies/{companyId}/equipment/{equipId}/{filename}
// users/{uid}/profile/{filename}
```

### Regras

- **Sempre comprimir imagens** antes do upload usando `flutter_image_compress`
- **Salvar URL no Firestore** após upload bem-sucedido antes de fechar o fluxo
- **Nunca bloquear a UI** durante uploads — usar `async/await` com indicadores de progresso

---

## 16. NOTIFICAÇÕES

### Push Notifications (FCM)

- Inicialização em `PushNotificationService.initialize()` após autenticação
- Handler de background registrado em `main()` com `@pragma('vm:entry-point')`
- **Nunca** inicializar FCM antes do Firebase estar inicializado

### Local Notifications

- Usar `LocalNotificationService` para notificações locais
- Inicializado em `main()` antes do `runApp()`

---

## 17. OFFLINE / CACHE

```dart
// Configuração definida em main.dart — NÃO alterar
firestore.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

### Regras

- **Mapas** usam `flutter_map_tile_caching` (FMTC) para cache de tiles
- FMTC é inicializado em `main()` via `FMTCObjectBoxBackend().initialise()`
- **QR codes** de equipamentos funcionam offline (apenas leitura)
- **Criar/editar dados** requer conexão (Firestore faz fila local automaticamente)

---

## 18. PDF E RELATÓRIOS

| Serviço               | Responsabilidade                           |
|-----------------------|--------------------------------------------|
| `PdfGeneratorService` | Relatório de execução de OS               |
| `QuotationPdfService` | PDF de cotação para o cliente             |

- Usar biblioteca `pdf` (^3.11.3) + `printing` (^5.14.2)
- PDFs são gerados em memória e compartilhados via `share_plus`

---

## 19. ANÁLISE ESTÁTICA (LINT)

```yaml
# analysis_options.yaml — regras ativas
include: package:flutter_lints/flutter.yaml
```

- **Zero warnings são aceitos** no CI — resolver todos antes de commitar
- Usar `dart fix --apply` para correções automáticas
- Usar `dart format .` antes de qualquer PR

---

## 20. CHECKLIST DE IMPLEMENTAÇÃO

Antes de implementar qualquer feature nova ou modificação, responda:

- [ ] A alteração afeta o multi-tenancy? → Usar `FirestoreHelper.companyCollection()`
- [ ] Há um model, widget ou serviço existente que pode ser reutilizado?
- [ ] A lógica pertence à camada correta (screen/service/model)?
- [ ] Strings de UI estão sendo adicionadas ao `.arb` de todos os idiomas?
- [ ] Cores hardcoded estão sendo usadas? → Substituir por `AppColors`
- [ ] O Audit Log é necessário? → Adicionar evento à subcoleção `events`
- [ ] A operação pode falhar offline? → Tratar com try/catch e feedback ao usuário
- [ ] Há impacto nas Firestore Rules? → Atualizar `firestore.rules`
- [ ] Novos campos no Firestore? → Atualizar `fromMap` / `toMap` do model correspondente
- [ ] O dark theme foi testado?

---

## 21. DEPENDÊNCIAS APROVADAS

> Não adicionar dependências novas sem avaliação de impacto no `pubspec.yaml`.

| Pacote                    | Versão      | Propósito                         |
|---------------------------|-------------|-----------------------------------|
| `provider`                | ^6.1.1      | Gerenciamento de estado           |
| `go_router`               | ^13.2.0     | Navegação declarativa             |
| `cloud_firestore`         | ^5.6.0      | Banco de dados                    |
| `firebase_auth`           | ^5.3.3      | Autenticação                      |
| `firebase_storage`        | ^12.4.0     | Armazenamento de arquivos         |
| `firebase_messaging`      | ^15.1.0     | Push notifications                |
| `firebase_analytics`      | ^11.6.0     | Analytics                         |
| `flutter_map`             | ^8.2.2      | Mapas (OpenStreetMap)             |
| `flutter_map_tile_caching`| ^10.1.1     | Cache de mapas offline            |
| `geolocator`              | ^11.0.0     | GPS / Geolocalização              |
| `mobile_scanner`          | ^5.2.3      | Leitor de QR code                 |
| `qr_flutter`              | ^4.1.0      | Gerador de QR code                |
| `image_picker`            | ^1.1.2      | Câmera e galeria                  |
| `flutter_image_compress`  | ^2.3.0      | Compressão de imagens             |
| `pdf`                     | ^3.11.3     | Geração de PDF                    |
| `printing`                | ^5.14.2     | Impressão e visualização PDF      |
| `speech_to_text`          | ^7.3.0      | Reconhecimento de voz             |
| `google_sign_in`          | ^6.2.2      | Auth Google                       |
| `google_fonts`            | ^6.1.0      | Google Fonts                      |
| `share_plus`              | ^10.0.0     | Compartilhamento                  |
| `shimmer`                 | ^3.0.0      | Loading skeleton                  |
| `intl`                    | any         | Formatação de datas/números       |
| `shared_preferences`      | ^2.2.2      | Preferências locais               |
| `flutter_dotenv`          | ^5.1.0      | Variáveis de ambiente             |
| `encrypt`                 | ^5.0.3      | Criptografia local                |

---

## 22. O QUE NUNCA FAZER

1. ❌ Acessar Firestore sem escopo de `companyId`
2. ❌ Deletar documentos do Firestore (usar soft delete)
3. ❌ Modificar (update/delete) eventos na subcoleção `events`
4. ❌ Criar OS sem deep clone do checklist template
5. ❌ Usar cores hardcoded ou purple/violet
6. ❌ Colocar lógica de negócio em widgets ou screens
7. ❌ Fazer chamadas ao Firebase diretamente nas screens
8. ❌ Criar novo serviço para funcionalidade já coberta por um existente
9. ❌ Ignorar suporte a dark theme
10. ❌ Strings de UI sem tradução no `.arb`
11. ❌ Upload de imagens sem compressão prévia
12. ❌ Inicializar Firebase fora do `main()`
13. ❌ Usar `Navigator.push` para rotas que precisam de URL (usar `context.go`)
14. ❌ Adicionar nova dependência sem consultar esta lista

---

*Última revisão: 2026-03-03 | Baseado em análise completa do código-fonte do Fixit*
