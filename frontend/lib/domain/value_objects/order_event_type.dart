enum EventType {
  created('ORDER_CREATED', 'Ordem criada'),
  statusChanged('STATUS_CHANGED', 'Status alterado'),
  technicianAssigned('TECHNICIAN_ASSIGNED', 'Técnico atribuído'),
  checklistItemUpdated('CHECKLIST_ITEM_UPDATED', 'Item de checklist atualizado'),
  photoUploaded('PHOTO_UPLOADED', 'Foto carregada'),
  executionStarted('EXECUTION_STARTED', 'Execução iniciada'),
  executionCompleted('EXECUTION_COMPLETED', 'Execução concluída');

  final String value;
  final String displayName;

  const EventType(this.value, this.displayName);

  factory EventType.fromString(String value) {
    return EventType.values.firstWhere(
      (e) => e.value == value.toUpperCase(),
      orElse: () => EventType.statusChanged,
    );
  }
}