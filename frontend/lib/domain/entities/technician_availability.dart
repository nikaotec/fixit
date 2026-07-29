import 'package:flutter/material.dart';

/// Entidade imutável que representa a configuração de disponibilidade de um técnico.
class TechnicianAvailability {
  final String userId;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final TimeOfDay lunchStart;
  final TimeOfDay lunchEnd;
  final List<int> workDays; // 1 = Segunda, 7 = Domingo (DateTime.monday ... DateTime.sunday)

  const TechnicianAvailability({
    required this.userId,
    this.startTime = const TimeOfDay(hour: 8, minute: 0),
    this.endTime = const TimeOfDay(hour: 18, minute: 0),
    this.lunchStart = const TimeOfDay(hour: 12, minute: 0),
    this.lunchEnd = const TimeOfDay(hour: 13, minute: 0),
    this.workDays = const [1, 2, 3, 4, 5], // Seg a Sex por padrão
  });

  factory TechnicianAvailability.fromMap(Map<String, dynamic> map, String userId) {
    TimeOfDay parseTime(String? str, TimeOfDay defaultTime) {
      if (str == null || !str.contains(':')) return defaultTime;
      final parts = str.split(':');
      return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? defaultTime.hour,
        minute: int.tryParse(parts[1]) ?? defaultTime.minute,
      );
    }

    return TechnicianAvailability(
      userId: userId,
      startTime: parseTime(map['startTime'], const TimeOfDay(hour: 8, minute: 0)),
      endTime: parseTime(map['endTime'], const TimeOfDay(hour: 18, minute: 0)),
      lunchStart: parseTime(map['lunchStart'], const TimeOfDay(hour: 12, minute: 0)),
      lunchEnd: parseTime(map['lunchEnd'], const TimeOfDay(hour: 13, minute: 0)),
      workDays: (map['workDays'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [1, 2, 3, 4, 5],
    );
  }

  Map<String, dynamic> toMap() {
    String formatTime(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return {
      'startTime': formatTime(startTime),
      'endTime': formatTime(endTime),
      'lunchStart': formatTime(lunchStart),
      'lunchEnd': formatTime(lunchEnd),
      'workDays': workDays,
    };
  }

  TechnicianAvailability copyWith({
    String? userId,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    TimeOfDay? lunchStart,
    TimeOfDay? lunchEnd,
    List<int>? workDays,
  }) {
    return TechnicianAvailability(
      userId: userId ?? this.userId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      lunchStart: lunchStart ?? this.lunchStart,
      lunchEnd: lunchEnd ?? this.lunchEnd,
      workDays: workDays ?? this.workDays,
    );
  }
}
