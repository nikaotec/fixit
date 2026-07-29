import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

class ExecutionStartResponse {
  final String executionId;
  final String maintenanceOrderId;
  final String equipmentId;
  final List<ExecutionChecklistItem> checklistItems;
  final String orderType;
  final String? problemDescription;

  ExecutionStartResponse({
    required this.executionId,
    required this.maintenanceOrderId,
    required this.equipmentId,
    required this.checklistItems,
    required this.orderType,
    this.problemDescription,
  });

  factory ExecutionStartResponse.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    final rawItems = (map['checklistItems'] as List? ?? []);
    final items = <ExecutionChecklistItem>[];
    for (int i = 0; i < rawItems.length; i++) {
      final itemMap = rawItems[i] as Map<String, dynamic>? ?? {};
      items.add(ExecutionChecklistItem.fromMap(itemMap, i));
    }
    return ExecutionStartResponse(
      executionId: docId,
      maintenanceOrderId: map['maintenanceOrderId']?.toString() ?? '',
      equipmentId: map['equipmentId']?.toString() ?? '',
      checklistItems: items,
      orderType: map['orderType'] ?? map['tipo'] ?? 'MANUTENCAO',
      problemDescription: map['problemDescription'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'maintenanceOrderId': maintenanceOrderId,
      'equipmentId': equipmentId,
      'checklistItems': checklistItems.map((i) => i.toMap()).toList(),
      'orderType': orderType,
      if (problemDescription != null) 'problemDescription': problemDescription,
      'startedAt': FieldValue.serverTimestamp(),
    };
  }
}

class ExecutionLookupResponse {
  final String maintenanceOrderId;
  final String? maintenanceOrderStatus;
  final String equipmentId;
  final String? equipmentName;
  final String? equipmentCode;
  final String? clientName;
  final String? scheduledFor;
  final String qrCodePayload;
  final double? equipmentLatitude;
  final double? equipmentLongitude;

  ExecutionLookupResponse({
    required this.maintenanceOrderId,
    required this.maintenanceOrderStatus,
    required this.equipmentId,
    required this.equipmentName,
    required this.equipmentCode,
    required this.clientName,
    required this.scheduledFor,
    required this.qrCodePayload,
    this.equipmentLatitude,
    this.equipmentLongitude,
  });

  factory ExecutionLookupResponse.fromMap(Map<String, dynamic> map) {
    return ExecutionLookupResponse(
      maintenanceOrderId: map['maintenanceOrderId']?.toString() ?? '',
      maintenanceOrderStatus: map['maintenanceOrderStatus'],
      equipmentId: map['equipmentId']?.toString() ?? '',
      equipmentName: map['equipmentName'],
      equipmentCode: map['equipmentCode'],
      clientName: map['clientName'],
      scheduledFor: map['scheduledFor'],
      qrCodePayload: map['qrCodePayload'] ?? '',
      equipmentLatitude: (map['equipmentLatitude'] as num?)?.toDouble(),
      equipmentLongitude: (map['equipmentLongitude'] as num?)?.toDouble(),
    );
  }
}

class ExecutionChecklistItem {
  final String id;
  final String descricao;
  final bool obrigatorioFoto;
  final bool critico;
  final String type;
  final String? commentVoice;

  ExecutionChecklistItem({
    required this.id,
    required this.descricao,
    required this.obrigatorioFoto,
    required this.critico,
    this.type = 'boolean',
    this.commentVoice,
  });

  factory ExecutionChecklistItem.fromMap(Map<String, dynamic> map, [int index = 0]) {
    final rawId = map['id']?.toString() ?? '';
    final desc = map['descricao']?.toString() ?? '';
    final fallbackId = rawId.isNotEmpty
        ? rawId
        : 'item_${index}_${desc.hashCode.abs()}';
    return ExecutionChecklistItem(
      id: fallbackId,
      descricao: desc,
      obrigatorioFoto: map['obrigatorioFoto'] ?? false,
      critico: map['critico'] ?? false,
      type: map['type'] ?? 'boolean',
      commentVoice: map['comment_voice'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao,
      'obrigatorioFoto': obrigatorioFoto,
      'critico': critico,
      'type': type,
      if (commentVoice != null) 'comment_voice': commentVoice,
    };
  }
}

class ExecutionItemResponse {
  final String id;

  ExecutionItemResponse({required this.id});

  factory ExecutionItemResponse.fromMap(
    Map<String, dynamic> map,
    String docId,
  ) {
    return ExecutionItemResponse(id: docId);
  }
}

class EvidenceResponse {
  final String id;
  final String url;

  EvidenceResponse({required this.id, required this.url});

  factory EvidenceResponse.fromMap(Map<String, dynamic> map, String docId) {
    return EvidenceResponse(id: docId, url: map['url'] ?? '');
  }
}
