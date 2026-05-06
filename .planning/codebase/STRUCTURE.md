---
title: STRUCTURE
date: 2026-05-06
---

# Directory Structure

## Project Root

```
fixit/
├── frontend/                 # Flutter app
├── functions/                # Firebase Cloud Functions
├── .env                      # Environment variables
├── firebase.json             # Firebase config
├── firestore.rules           # Firestore security rules
├── firestore.indexes.json    # Firestore indexes
├── storage.rules             # Storage security rules
├── docs/
│   └── PLAN.md               # Project plan
├── HISTORY.md                # Project history
├── ARCHITECTURE_RULES.md     # Architecture guidelines
└── README.md
```

---

## Frontend (`frontend/`)

```
frontend/
├── lib/
│   ├── main.dart                    # Entry point
│   ├── firebase_options.dart        # Firebase config
│   ├── providers/
│   │   └── user_provider.dart       # Global state
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── registration_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── service_orders_screen.dart
│   │   ├── order_details_screen.dart
│   │   ├── create_service_order_screen.dart
│   │   ├── create_client_screen.dart
│   │   ├── clients_list_screen.dart
│   │   ├── technicians_screen.dart
│   │   ├── technician_profile_screen.dart
│   │   ├── inventory_screen.dart
│   │   ├── checklist_templates_screen.dart
│   │   ├── checklist_template_details_screen.dart
│   │   ├── checklist_screen.dart
│   │   ├── execution_flow_screen.dart
│   │   ├── execution_review_screen.dart
│   │   ├── execution_report_preview_screen.dart
│   │   ├── maintenance_execution_entry_screen.dart
│   │   ├── quotation_editor_screen.dart
│   │   ├── quotation_preview_screen.dart
│   │   ├── quotation_approval_screen.dart
│   │   ├── notifications_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── add_edit_equipment_screen.dart
│   │   ├── equipment_details_screen.dart
│   │   ├── create_checklist_template_screen.dart
│   │   ├── design_system_demo_screen.dart
│   │   └── profile/
│   │       ├── user_profile_screen.dart
│   │       └── edit_profile_screen.dart
│   ├── services/
│   │   ├── google_auth_service.dart
│   │   ├── firestore_order_service.dart
│   │   ├── firestore_client_service.dart
│   │   ├── firestore_technician_service.dart
│   │   ├── firestore_quotation_service.dart
│   │   ├── firestore_inventory_service.dart
│   │   ├── firestore_execution_service.dart
│   │   ├── firestore_equipment_service.dart
│   │   ├── firestore_checklist_service.dart
│   │   ├── firestore_profile_service.dart
│   │   ├── firestore_notification_service.dart
│   │   ├── firestore_helper.dart
│   │   ├── storage_service.dart
│   │   ├── local_notification_service.dart
│   │   ├── push_notification_service.dart
│   │   ├── pdf_generator_service.dart
│   │   ├── quotation_pdf_service.dart
│   │   ├── quotation_service.dart
│   │   ├── analytics_service.dart
│   │   ├── expert_score_service.dart
│   │   ├── affiliate_search_service.dart
│   │   ├── geocoding_service.dart
│   │   ├── geojson_service.dart
│   │   ├── speech_service.dart
│   │   ├── device_service.dart
│   │   └── order_event_utils.dart
│   ├── models/
│   │   ├── order.dart
│   │   ├── user_profile.dart
│   │   ├── technician.dart
│   │   ├── quotation.dart
│   │   ├── quotation_model.dart
│   │   ├── inventory_item.dart
│   │   ├── execution_models.dart
│   │   ├── order_event.dart
│   │   └── local_photo.dart
│   ├── widgets/
│   │   ├── signature_pad_widget.dart
│   │   ├── equipment_qr_dialog.dart
│   │   ├── mandatory_photo_widget.dart
│   │   ├── company_map_widget.dart
│   │   ├── status_badge.dart
│   │   ├── shimmer_loading.dart
│   │   ├── offline_banner.dart
│   │   ├── floating_warning_card.dart
│   │   ├── neumorphic_button.dart
│   │   ├── neumorphic_input.dart
│   │   ├── neumorphic_container.dart
│   │   ├── adaptive_scaffold.dart
│   │   └── design_system_widgets.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── app_colors.dart
│   │   └── app_typography.dart
│   ├── utils/
│   │   └── (utility files)
│   └── l10n/
│       ├── app_localizations.dart (generated)
│       ├── app_localizations_en.dart
│       ├── app_localizations_pt.dart
│       └── ... (other locales)
├── test/                          # Unit tests
│   ├── models/
│   │   └── order_event_test.dart
│   └── services/
│       └── firestore_order_service_test.dart
├── integration_test/
│   └── app_flow_test.dart
├── pubspec.yaml
├── l10n.yaml
├── analysis_options.yaml
├── firebase.json
└── .env
```

---

## Backend (`functions/`)

```
functions/
├── src/
│   ├── index.ts                 # Main entry point
│   ├── analytics/
│   │   └── calculateMTBF.ts    # MTBF calculation
│   └── notifications/           # Notification handlers
├── package.json
├── tsconfig.json
├── firebase-debug.log
└── .eslintrc.js
```

---

## Key Locations

| Purpose | File Path |
|---------|-----------|
| App entry | `frontend/lib/main.dart` |
| Auth state | `frontend/lib/providers/user_provider.dart` |
| Routing | `frontend/lib/main.dart` (GoRouter) |
| Theme | `frontend/lib/theme/app_theme.dart` |
| Main Firestore service | `frontend/lib/services/firestore_order_service.dart` |
| PDF generation | `frontend/lib/services/pdf_generator_service.dart` |
| Push notifications | `frontend/lib/services/push_notification_service.dart` |
| Analytics | `functions/src/analytics/calculateMTBF.ts` |

---

## Naming Conventions

### Files
- `snake_case.dart` for all files
- `service_name_service.dart` for services
- `model_name.dart` for models
- `screen_name_screen.dart` for screens

### Classes
- `CamelCase` for class names
- `PascalCase` for enums

### Variables
- `camelCase` for local variables
- `_camelCase` for private members

---

## Firestore Collections

- `users` — User profiles
- `technicians` — Technician data
- `clients` — Client records
- `orders` — Service orders
- `quotations` — Quotes/estimates
- `checklists` — Checklist templates
- `inventory` — Inventory items
- `notifications` — Push notification records