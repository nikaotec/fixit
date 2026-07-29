import 'package:cloud_firestore/cloud_firestore.dart';

enum ScheduleBlockReason {
  indisponivel,
  folga,
  ferias,
  treinamento,
  atendimentoExterno,
  licenca;

  String get displayName {
    switch (this) {
      case ScheduleBlockReason.indisponivel:
        return 'Indisponível';
      case ScheduleBlockReason.folga:
        return 'Folga';
      case ScheduleBlockReason.ferias:
        return 'Férias';
      case ScheduleBlockReason.treinamento:
        return 'Treinamento';
      case ScheduleBlockReason.atendimentoExterno:
        return 'Atendimento Externo';
      case ScheduleBlockReason.licenca:
        return 'Licença';
    }
  }

  static ScheduleBlockReason fromString(String? val) {
    switch (val?.toUpperCase()) {
      case 'FOLGA':
        return ScheduleBlockReason.folga;
      case 'FERIAS':
      case 'FÉRIAS':
        return ScheduleBlockReason.ferias;
      case 'TREINAMENTO':
        return ScheduleBlockReason.treinamento;
      case 'ATENDIMENTO_EXTERNO':
      case 'ATENDIMENTOEXTERNO':
        return ScheduleBlockReason.atendimentoExterno;
      case 'LICENCA':
      case 'LICENÇA':
        return ScheduleBlockReason.licenca;
      default:
        return ScheduleBlockReason.indisponivel;
    }
  }
}

class ScheduleBlock {
  final String id;
  final String userId;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final ScheduleBlockReason reason;
  final String? note;

  const ScheduleBlock({
    required this.id,
    required this.userId,
    required this.startDateTime,
    required this.endDateTime,
    required this.reason,
    this.note,
  });

  factory ScheduleBlock.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return ScheduleBlock(
      id: docId,
      userId: map['userId'] ?? '',
      startDateTime: parseDate(map['startDateTime']),
      endDateTime: parseDate(map['endDateTime']),
      reason: ScheduleBlockReason.fromString(map['reason']),
      note: map['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'startDateTime': Timestamp.fromDate(startDateTime),
      'endDateTime': Timestamp.fromDate(endDateTime),
      'reason': reason.name.toUpperCase(),
      'note': note,
    };
  }

  bool overlapsWith(DateTime date) {
    return date.isAfter(startDateTime.subtract(const Duration(seconds: 1))) &&
        date.isBefore(endDateTime.add(const Duration(seconds: 1)));
  }
}
