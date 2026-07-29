import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/domain/entities/technician_availability.dart';
import 'package:fixit/domain/entities/schedule_block.dart';
import 'package:fixit/domain/usecases/schedule_slot_calculator.dart';
import 'package:fixit/models/order.dart';

void main() {
  group('ScheduleSlotCalculator Tests', () {
    final availability = TechnicianAvailability(
      userId: 'tech1',
      startTime: const TimeOfDay(hour: 8, minute: 0),
      endTime: const TimeOfDay(hour: 17, minute: 0),
      lunchStart: const TimeOfDay(hour: 12, minute: 0),
      lunchEnd: const TimeOfDay(hour: 13, minute: 0),
      workDays: const [1, 2, 3, 4, 5],
    );

    final targetDate = DateTime(2026, 7, 22); // Quarta-feira (work day)

    test('deve calcular slots de horários do dia com almoço correto', () {
      final slots = ScheduleSlotCalculator.calculateDailySlots(
        date: targetDate,
        availability: availability,
        blocks: [],
        orders: [],
      );

      expect(slots.isNotEmpty, isTrue);
      // Deve ter slot de almoço às 12:00
      final lunchSlot = slots.firstWhere((s) => s.isLunch);
      expect(lunchSlot.startTime.hour, equals(12));
      expect(lunchSlot.endTime.hour, equals(13));
    });

    test('deve identificar bloqueio de folga ou férias no dia', () {
      final block = ScheduleBlock(
        id: 'b1',
        userId: 'tech1',
        startDateTime: DateTime(2026, 7, 22, 0, 0),
        endDateTime: DateTime(2026, 7, 22, 23, 59),
        reason: ScheduleBlockReason.folga,
      );

      final slots = ScheduleSlotCalculator.calculateDailySlots(
        date: targetDate,
        availability: availability,
        blocks: [block],
        orders: [],
      );

      expect(slots.every((s) => s.isBlocked), isTrue);
    });

    test('deve encaixar ordem de serviço atribuída no slot correspondente', () {
      final order = Order(
        id: '154',
        cliente: Cliente(id: 'c1', nome: 'Cliente Teste'),
        equipamento: Equipamento(id: 'eq1', nome: 'Bomba Hidráulica', codigo: 'EQ1', qrCode: 'QR1'),
        checklist: Checklist(id: 'chk1', nome: 'Checklist', itens: const []),
        dataCriacao: DateTime(2026, 7, 22),
        dataPrevista: DateTime(2026, 7, 22, 10, 0),
        status: 'ACEITA',
        priority: 'MEDIA',
        orderType: 'MANUTENCAO',
        responsavel: UserSummary(id: 'tech1', name: 'Técnico 1', email: 'tech1@test.com'),
      );

      final slots = ScheduleSlotCalculator.calculateDailySlots(
        date: targetDate,
        availability: availability,
        blocks: [],
        orders: [order],
      );

      final osSlot = slots.firstWhere((s) => s.orderId == '154');
      expect(osSlot.isOccupied, isTrue);
      expect(osSlot.startTime.hour, equals(10));
    });

    test('deve calcular próximo horário livre', () {
      final now = DateTime(2026, 7, 22, 10, 30);
      final nextFree = ScheduleSlotCalculator.getNextFreeSlotText(
        now: now,
        availability: availability,
        blocks: [],
        orders: [],
      );

      expect(nextFree, contains('Livre agora'));
    });
  });
}
