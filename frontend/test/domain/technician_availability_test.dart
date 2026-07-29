import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/entities/technician_availability.dart';

void main() {
  group('TechnicianAvailability Tests', () {
    test('deve desserializar corretamente tipos numéricos e dias da semana', () {
      final map = {
        'startTime': '07:00',
        'endTime': '19:00',
        'lunchStart': '12:30',
        'lunchEnd': '13:30',
        'workDays': [1, 2, 3, 4, 5, 6, 7], // Incluindo Domingo (7)
      };

      final availability = TechnicianAvailability.fromMap(map, 'tech123');

      expect(availability.startTime.hour, equals(7));
      expect(availability.endTime.hour, equals(19));
      expect(availability.lunchStart.hour, equals(12));
      expect(availability.lunchStart.minute, equals(30));
      expect(availability.workDays, contains(7)); // Domingo
    });
  });
}
