enum OrderStatus {
  aberta('ABERTA', 'Aberta', isOpen: true),
  atribuida('ATRIBUIDA', 'Atribuída', isOpen: true),
  emAndamento('EM_ANDAMENTO', 'Em Andamento', isOpen: true),
  emRevisao('EM_REVISAO', 'Em Revisao', isOpen: true),
  concluida('CONCLUIDA', 'Concluída', isFinal: true),
  cancelada('CANCELADA', 'Cancelada', isFinal: true),
  desconhecido('DESCONHECIDO', 'Desconhecido');

  final String value;
  final String displayName;
  final bool isOpen;
  final bool isFinal;

  const OrderStatus(this.value, this.displayName, {this.isOpen = false, this.isFinal = false});

  factory OrderStatus.fromString(String value) {
    final upper = value.toUpperCase();
    if (upper == 'EM_EXECUCAO' || upper == 'EM_EXECUÇÃO') {
      return OrderStatus.emAndamento;
    }
    if (upper == 'FINALIZADA') {
      return OrderStatus.concluida;
    }
    return OrderStatus.values.firstWhere(
      (s) => s.value == upper,
      orElse: () => OrderStatus.desconhecido,
    );
  }

  bool canTransitionTo(OrderStatus target) {
    final transitions = {
      OrderStatus.aberta: [OrderStatus.atribuida, OrderStatus.cancelada],
      OrderStatus.atribuida: [OrderStatus.emAndamento, OrderStatus.cancelada],
      OrderStatus.emAndamento: [OrderStatus.emRevisao, OrderStatus.cancelada],
      OrderStatus.emRevisao: [OrderStatus.concluida, OrderStatus.emAndamento, OrderStatus.cancelada],
    };
    return transitions[this]?.contains(target) ?? false;
  }
}