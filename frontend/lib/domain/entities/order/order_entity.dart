import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_status.dart';

enum Priority {
  baixa('BAIXA', 'Baixa'),
  media('MEDIA', 'Média'),
  alta('ALTA', 'Alta'),
  urgente('URGENTE', 'Urgente');

  final String value;
  final String displayName;

  const Priority(this.value, this.displayName);

  factory Priority.fromString(String value) {
    return Priority.values.firstWhere(
      (p) => p.value == value.toUpperCase(),
      orElse: () => Priority.media,
    );
  }
}

enum OrderType {
  manutencao('MANUTENCAO', 'Manutenção'),
  instalacao('INSTALACAO', 'Instalaçao'),
  inspecao('INSPEÇÃO', 'Inspeção'),
  calibracao('CALIBRACAO', 'Calibração');

  final String value;
  final String displayName;

  const OrderType(this.value, this.displayName);

  factory OrderType.fromString(String value) {
    return OrderType.values.firstWhere(
      (t) => t.value == value.toUpperCase(),
      orElse: () => OrderType.manutencao,
    );
  }
}

class InvalidStatusTransitionError extends Error {
  final OrderStatus from;
  final OrderStatus to;

  InvalidStatusTransitionError(this.from, this.to);

  @override
  String toString() =>
      'Transição inválida de ${from.displayName} para ${to.displayName}';
}

class ChecklistItemExecution {
  final String id;
  final String description;
  final bool required;
  final bool requiredPhoto;
  final bool critical;
  final bool completed;
  final String? photoUrl;
  final String? observation;
  final DateTime? completedAt;
  final String? completedBy;

  const ChecklistItemExecution({
    required this.id,
    required this.description,
    required this.required,
    required this.requiredPhoto,
    required this.critical,
    this.completed = false,
    this.photoUrl,
    this.observation,
    this.completedAt,
    this.completedBy,
  });

  ChecklistItemExecution copyWith({
    bool? completed,
    String? photoUrl,
    String? observation,
    DateTime? completedAt,
    String? completedBy,
  }) {
    return ChecklistItemExecution(
      id: id,
      description: description,
      required: required,
      requiredPhoto: requiredPhoto,
      critical: critical,
      completed: completed ?? this.completed,
      photoUrl: photoUrl ?? this.photoUrl,
      observation: observation ?? this.observation,
      completedAt: completedAt ?? this.completedAt,
      completedBy: completedBy ?? this.completedBy,
    );
  }
}

class OrderEntity {
  final OrderId id;
  final OrderStatus status;
  final Priority priority;
  final OrderType orderType;
  final String? problemDescription;
  final String? equipmentBrand;
  final String? equipmentModel;
  final String? equipmentId;
  final String? checklistId;
  final List<ChecklistItemExecution> checklistExecution;
  final String? clientId;
  final String? creatorId;
  final String? technicianId;
  final DateTime? scheduledDate;
  final DateTime? createdAt;
  final DateTime? finishedAt;
  final DateTime? executionStartAt;
  final int? executionMinutes;

  const OrderEntity({
    required this.id,
    required this.status,
    required this.priority,
    required this.orderType,
    this.problemDescription,
    this.equipmentBrand,
    this.equipmentModel,
    this.equipmentId,
    this.checklistId,
    this.checklistExecution = const [],
    this.clientId,
    this.creatorId,
    this.technicianId,
    this.scheduledDate,
    this.createdAt,
    this.finishedAt,
    this.executionStartAt,
    this.executionMinutes,
  });

  bool get canStart =>
      status == OrderStatus.atribuida ||
      status == OrderStatus.emAndamento;

  bool get canComplete =>
      status == OrderStatus.emAndamento &&
      checklistExecution.isNotEmpty &&
      checklistExecution.every((item) =>
          !item.required || item.completed);

  bool get isOpen => status.isOpen;

  bool get isFinal => status.isFinal;

  bool get allRequiredItemsCompleted =>
      checklistExecution.every((item) => !item.required || item.completed);

  OrderEntity transitionTo(OrderStatus newStatus) {
    if (!status.canTransitionTo(newStatus)) {
      throw InvalidStatusTransitionError(status, newStatus);
    }
    return copyWith(status: newStatus);
  }

  OrderEntity copyWith({
    OrderId? id,
    OrderStatus? status,
    Priority? priority,
    OrderType? orderType,
    String? problemDescription,
    String? equipmentBrand,
    String? equipmentModel,
    String? equipmentId,
    String? checklistId,
    List<ChecklistItemExecution>? checklistExecution,
    String? clientId,
    String? creatorId,
    String? technicianId,
    DateTime? scheduledDate,
    DateTime? createdAt,
    DateTime? finishedAt,
    DateTime? executionStartAt,
    int? executionMinutes,
  }) {
    return OrderEntity(
      id: id ?? this.id,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      orderType: orderType ?? this.orderType,
      problemDescription: problemDescription ?? this.problemDescription,
      equipmentBrand: equipmentBrand ?? this.equipmentBrand,
      equipmentModel: equipmentModel ?? this.equipmentModel,
      equipmentId: equipmentId ?? this.equipmentId,
      checklistId: checklistId ?? this.checklistId,
      checklistExecution: checklistExecution ?? this.checklistExecution,
      clientId: clientId ?? this.clientId,
      creatorId: creatorId ?? this.creatorId,
      technicianId: technicianId ?? this.technicianId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      createdAt: createdAt ?? this.createdAt,
      finishedAt: finishedAt ?? this.finishedAt,
      executionStartAt: executionStartAt ?? this.executionStartAt,
      executionMinutes: executionMinutes ?? this.executionMinutes,
    );
  }
}