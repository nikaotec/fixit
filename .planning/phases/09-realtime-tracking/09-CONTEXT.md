# Phase 9: Real-time Tracking - Context

**Gathered:** 2026-05-14
**Status:** Ready for planning

<domain>
## Phase Boundary

Cliente acompanha ETA em tempo real do técnico. Sistema envía notifications quando técnico inicia serviço. Cliente pode ver histórico de status.

**Decision:** Usar MQTT em vez de Firestore listeners (custo alto).
</domain>

<decisions>
## Implementation Decisions

### MQTT Broker
- **D-01:** Usar HiveMQ Cloud (free tier até 100 connections)
- **D-02:** TLS/SSL na porta 8883
- **D-03:** Topic por OS: `fixit/orders/{orderId}/location`

### Location Updates
- **D-04:** Técnico publica localização a cada 30 segundos quando em serviço
- **D-05:** Cliente subscreve ao topic quando abre link de tracking
- **D-06:** Histórico de posições não é almacenado (economia)

### Tracking Link
- **D-07:** Link único com hash: `fixit.app/track/{orderId}/{uniqueHash}`
- **D-08:** Hash expira após 24 horas ou quando OS concluída
- **D-09:** Link acessível via web (webview Flutter ou PWA)

### Notifications
- **D-10:** Usar FCM existente para notificações (não MQTT)
- **D-11:** Notificar: técnico iniciou, técnico chegou, serviço concluído

### Order History
- **D-12:** Usar OrderEvents existentes (já implementado)
- **D-13:** Display timeline simples na tela de tracking

</decisions>

<canonical_refs>
## Canonical References

### Project
- `.planning/PROJECT.md` — Project context, constraints
- `.planning/REQUIREMENTS.md` — TRCK-01 a TRCK-04 requirements

### Existing Code
- `frontend/lib/services/geolocator.dart` — Location tracking existente
- `frontend/lib/models/order.dart` — OrderEntity com status
- `frontend/lib/models/order_event.dart` — OrderEvents para histórico
- `firebase_messaging` — FCM já configurado

### MQTT Flutter
- `mqtt_client` package — pub.dev/mqtt_client

</code_context>

<specifics>
## Specific Ideas

### Technician Flow
1. Técnico inicia OS → inicia publication MQTT
2. A cada 30s → publish {lat, lng, timestamp}
3. Ao concluir → desconecta e notifica cliente

### Client Flow
1. Cliente recebe link tracking (SMS/email)
2. Abre link → webview ou app externo
3. Conecta MQTT → subscribe topic
4. Recebe updates em tempo real

### Web Tracking URL
- `https://fixit.app/track/{orderId}/{hash}`
- Web app simples: conecta MQTT, mostra mapa com técnico
- Fallback: se MQTT fail, mostra última posição conhecida

</specifics>

<deferred>
## Deferred Ideas

- Tracking por WhatsApp (futuro)
- Video call quando técnico chega (v3)
- Chat em tempo real (v2.1)

</deferred>

---

*Phase: 9-Real-time Tracking*
*Context gathered: 2026-05-14*