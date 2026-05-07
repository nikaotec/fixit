# Migration Plan: Screens → Providers

## Objetivo
Migrar as 8 screens que ainda usam `FirestoreOrderService` e `FirestoreClientService` diretamente para usar `OrderProvider` e `ClientProvider`.

## Screens para Migrar

| # | Arquivo | Service | Provider Alvo | Complexidade |
|---|---------|---------|---------------|---------------|
| 1 | `service_orders_screen.dart` | FirestoreOrderService | OrderProvider | Alta |
| 2 | `dashboard_screen.dart` | FirestoreOrderService | OrderProvider | Média |
| 3 | `clients_list_screen.dart` | FirestoreClientService | ClientProvider | Média |
| 4 | `order_details_screen.dart` | FirestoreOrderService | OrderProvider | Alta |
| 5 | `create_service_order_screen.dart` | FirestoreOrderService | OrderProvider | Alta |
| 6 | `create_client_screen.dart` | FirestoreClientService | ClientProvider | Alta |
| 7 | `add_edit_equipment_screen.dart` | FirestoreClientService | ClientProvider | Baixa |
| 8 | `maintenance_execution_entry_screen.dart` | FirestoreOrderService | OrderProvider | Alta |

## Ordem Recomendada

1. **clients_list_screen.dart** (Média) - Mais simples
2. **dashboard_screen.dart** (Média) - Só leitura
3. **add_edit_equipment_screen.dart** (Baixa) - Poucas operações
4. **order_details_screen.dart** (Alta) - Atualizações
5. **create_service_order_screen.dart** (Alta) - Criação complexa
6. **create_client_screen.dart** (Alta) - Criação/atualização
7. **service_orders_screen.dart** (Alta) - Lista + streams
8. **maintenance_execution_entry_screen.dart** (Alta) - Execução

## Template de Migração

### Step 1: Adicionar import do Provider
```dart
import '../providers/order_provider.dart'; // ou client_provider.dart
```

### Step 2: No initState, carregar dados
```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    context.read<OrderProvider>().loadOrders();
  });
}
```

### Step 3: Substituir chamadas de service
```dart
// ANTES:
final list = await FirestoreOrderService.getAll();

// DEPOIS:
await orderProvider.loadOrders();
final list = orderProvider.orders;
```

### Step 4: Usar provider states
```dart
// Ao invés de _isLoading local
final isLoading = orderProvider.isLoading;
final error = orderProvider.error;
```

## Alternativa: Migration Facades

Se não quiser migrar todas as screens agora, criar facades:

```dart
// lib/core/migration/facades/order_facade.dart
class OrderServiceFacade {
  static Future<List<Order>> getAll() async {
    final provider = getIt<OrderProvider>();
    await provider.loadOrders();
    return provider.orders.map(_toLegacyModel).toList();
  }
}
```

## Checklist de Migração

Para cada screen:

- [ ] 1. Identificar métodos do service usados
- [ ] 2. Encontrar provider equivalente
- [ ] 3. Adicionar import do provider
- [ ] 4. Substituir FirestoreXxxService por provider
- [ ] 5. Usar provider.isLoading para loading state
- [ ] 6. Usar provider.error para error handling
- [ ] 7. Testar funcionalidade

## Status Atual

| Componente | Status |
|------------|--------|
| Domain Layer | ✅ Completo |
| Data Layer | ✅ Completo |
| Providers (Order, Client) | ✅ Migrados para Use Cases |
| Screens | ⚠️ 8 usam services (funcionam) |

## Próximos Passos

1. Executar migração screen por screen
2. Testar cada screen após migração
3. Remover imports de services quando todas migradas

---

*Plano criado: 2026-05-06*