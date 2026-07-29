import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/domain/domain.dart';

class OrderMapper {
  static OrderEntity fromMap(Map<String, dynamic> map, String docId) {
    final instanciado = (map['checklistInstanciado'] as List<dynamic>? ?? [])
        .map((i) => _checklistItemFromMap(i as Map<String, dynamic>))
        .toList();

    return OrderEntity(
      id: OrderId(map['id']?.toString() ?? docId),
      status: OrderStatus.fromString(map['status'] ?? 'ABERTA'),
      priority: Priority.fromString(map['prioridade'] ?? map['priority'] ?? 'MEDIA'),
      orderType: OrderType.fromString(map['tipo'] ?? map['orderType'] ?? 'MANUTENCAO'),
      problemDescription: map['problemDescription'],
      equipmentBrand: map['equipmentBrand'],
      equipmentModel: map['equipmentModel'],
      equipmentId: map['equipamentoId'],
      checklistId: map['checklistId'],
      checklistExecution: instanciado,
      clientId: map['clienteId'],
      creatorId: map['criador']?['id'],
      technicianId: map['responsavelId'],
      scheduledDate: _parseTimestamp(map['dataPrevista']),
      createdAt: _parseTimestamp(map['dataCriacao']),
      finishedAt: _parseTimestamp(map['dataFinalizacao']),
      executionStartAt: _parseTimestamp(map['dataInicioExecucao']),
      executionMinutes: map['tempoExecucaoMinutos'] as int?,
    );
  }

  static Map<String, dynamic> toMap(OrderEntity order) {
    return {
      'id': order.id.value,
      'status': order.status.value,
      'prioridade': order.priority.value,
      'tipo': order.orderType.value,
      if (order.problemDescription != null) 'problemDescription': order.problemDescription,
      if (order.equipmentBrand != null) 'equipmentBrand': order.equipmentBrand,
      if (order.equipmentModel != null) 'equipmentModel': order.equipmentModel,
      if (order.equipmentId != null) 'equipamentoId': order.equipmentId,
      if (order.checklistId != null) 'checklistId': order.checklistId,
      'checklistInstanciado': order.checklistExecution
          .map((i) => _checklistItemToMap(i))
          .toList(),
      if (order.clientId != null) 'clienteId': order.clientId,
      if (order.creatorId != null) 'criador': {'id': order.creatorId},
      if (order.technicianId != null) 'responsavelId': order.technicianId,
      if (order.scheduledDate != null)
        'dataPrevista': Timestamp.fromDate(order.scheduledDate!),
      'dataCriacao': order.createdAt != null
          ? Timestamp.fromDate(order.createdAt!)
          : FieldValue.serverTimestamp(),
      if (order.finishedAt != null)
        'dataFinalizacao': Timestamp.fromDate(order.finishedAt!),
      if (order.executionStartAt != null)
        'dataInicioExecucao': Timestamp.fromDate(order.executionStartAt!),
      if (order.executionMinutes != null)
        'tempoExecucaoMinutos': order.executionMinutes,
    };
  }

  static ChecklistItemExecution _checklistItemFromMap(Map<String, dynamic> map) {
    return ChecklistItemExecution(
      id: map['id']?.toString() ?? '',
      description: map['descricao'] ?? '',
      required: map['obrigatorio'] ?? map['critico'] ?? false,
      requiredPhoto: map['obrigatorioFoto'] ?? false,
      critical: map['critico'] ?? false,
      completed: map['completed'] ?? false,
      photoUrl: map['fotoUrl'],
      observation: map['observacao'],
      completedAt: _parseTimestamp(map['completedAt']),
      completedBy: map['completedBy'],
    );
  }

  static Map<String, dynamic> _checklistItemToMap(ChecklistItemExecution item) {
    return {
      'id': item.id,
      'descricao': item.description,
      'obrigatorio': item.required,
      'obrigatorioFoto': item.requiredPhoto,
      'critico': item.critical,
      'completed': item.completed,
      if (item.photoUrl != null) 'fotoUrl': item.photoUrl,
      if (item.observation != null) 'observacao': item.observation,
      if (item.completedAt != null)
        'completedAt': Timestamp.fromDate(item.completedAt!),
      if (item.completedBy != null) 'completedBy': item.completedBy,
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}