# Design: Clean Architecture + SOLID + TDD

## Problema Atual

O código atual apresenta vários code smells e problemas de design:

| Problema | Local | Impacto |
|---------|-------|--------|
| **God Classes** | `Order`, `FirestoreOrderService` | Difícil testar, alterar |
| **Primitive Obsession** | `String id`, `String status` | Sem validação, tipo inseguro |
| **Mixed Responsibilities** | service faz CRUD + regras + analytics | Violação SRP |
| **No Abstractions** | Dependência direta no Firestore | Impossível testar |
| **No Tests** | Nenhum teste existente | Bugs não detectados |
| **Anemic Models** | Models apenas com dados | Sem comportamento |

## Arquitetura Alvo

```
lib/
├── domain/                    # Camada de domínio (pure Dart)
│   ├── entities/              # Entidades com comportamento
│   │   ├── order/
│   │   │   ├── order.dart
│   │   │   ├── order_status.dart
│   │   │   ├── priority.dart
│   │   │   └── checklist.dart
│   │   ├── client/
│   │   │   ├── client.dart
│   │   │   └── client_id.dart
│   │   └── technician/
│   │       └── technician.dart
│   ├── value_objects/        # Value Objects imutáveis
│   │   ├── order_id.dart
│   │   ├── email.dart
│   │   ├── address.dart
│   │   └── money.dart
│   ├── repositories/          # Abstrações (interfaces)
│   │   ├── order_repository.dart
│   │   └── client_repository.dart
│   └── services/              # Domain Services
│       ├── order_service.dart
│       └── validation_service.dart
├── data/                      # Camada de dados
│   ├── mappers/              # Mapper DTO ↔ Domain
│   ├── repositories/         # Implementações concretas
│   └── datasources/          # Firebase/Firestore
├── presentation/             # Camada de apresentação
│   ├── providers/            # Providers ( estado)
│   ├── screens/
│   └── widgets/
└── core/                      # Utilitários
    ├── errors/
    ├── usecases/
    └── extensions/
```

## Value Objects (Obrigatórios)

```dart
// domain/value_objects/order_id.dart
final class OrderId {
  final String value;
  const OrderId(this.value);
  
  factory OrderId.generate() => OrderId(...);
  factory OrderId.from(String id) => OrderId(id);
  
  bool get isValid => value.length >= 10;
}

// domain/value_objects/email.dart
final class Email {
  final String value;
  const Email(this.value);
  
  factory Email(String value) {
    if (!_emailRegex.hasMatch(value)) {
      throw ArgumentError('Email inválido');
    }
    return Email._(value);
  }
}
```

## Entities (Com Comportamento)

```dart
// domain/entities/order/order.dart
sealed class Order {
  String get id;
  OrderStatus get status;
  Priority get priority;
  
  bool get canStart  => status == OrderStatus.assigned;
  bool get canComplete => status == OrderStatus.inProgress && checklist.isComplete;
  bool get isOpen => status == OrderStatus.open;
  
  Order transitionTo(OrderStatus newStatus);
}

// Domain Events (para audit log)
abstract class OrderEvent {
  String get orderId;
  DateTime get timestamp;
  String get userId;
}
```

## Repositories (Abstrações)

```dart
// domain/repositories/order_repository.dart
abstract class OrderRepository {
  Future<List<Order>> getAll();
  Future<Order?> getById(OrderId id);
  Future<Order> save(Order order);
  Future<void> delete(OrderId id);
  
  Stream<List<Order>> watchAll();
}
```

## Dependency Inversion

```
┌─────────────────┐
│  Domain Layer   │  ← High-level (depends on abstraction)
└────────┬────────┘
         │
    ┌────┴────┐
    │  Abstra │
    │(Interface)
    └────┬────┘
         │
┌────────┴────────┐
│  Data Layer     │  ← Low-level (depends on abstraction)
│  Firestore impl │
└─────────────────┘
```

## TDD Workflow

```
1. RED    → Escreve teste que falha
2. GREEN → Escreve código mínimo para passar
3. REFACTOR → Aplica SOLID, limpa código

Testes: domain/test/entities/order_test.dart
```

## Migração Incremental

### Fase 1: Value Objects
- Criar `OrderId`, `Email`, `Address`
- Criar testes primeiro (TDD)
- Migrar referências gradualmente

### Fase 2: Entities
- Transformar `Order` em sealed class
- Adicionar comportamento (canStart, canComplete)
- Criar Domain Events para audit log

### Fase 3: Repositories
- Definir interfaces no domínio
- Implementar `FirestoreOrderRepository`
- Usar adapters para manter compatibilidade

### Fase 4: Services
- Extrair regras de negócio para Domain Services
- Remover lógica de `FirestoreOrderService`
- Deixar serviço apenas para dados

### Fase 5: TDD Complete
- 100% cobertura de domínio
- Testes de integração
- CI/CD com testes automatizados

## Critério de Sucesso

| Métrica | Atual | Alvo |
|--------|-------|------|
| Cobertura de testes | 0% | ≥80% |
| Camadas bem definidas | Não | Sim |
| Value Objects | Não | Sim |
| Dependências injetadas | Não | Sim |
| Testável | Não | Sim |

---
*Design: 2025-05-06 refactoring para SOLID + Clean Architecture + TDD*