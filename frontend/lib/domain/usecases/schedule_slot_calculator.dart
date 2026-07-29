
import '../entities/technician_availability.dart';
import '../entities/schedule_block.dart';
import '../entities/schedule_slot.dart';
import '../../models/order.dart';

class ScheduleSlotCalculator {
  /// Gera a lista de slots por hora do dia para a visualização da agenda do técnico.
  static List<ScheduleSlot> calculateDailySlots({
    required DateTime date,
    required TechnicianAvailability availability,
    required List<ScheduleBlock> blocks,
    required List<Order> orders,
  }) {
    final slots = <ScheduleSlot>[];

    // Verificar se o dia da semana é um dia trabalhado
    if (!availability.workDays.contains(date.weekday)) {
      final dayStart = DateTime(date.year, date.month, date.day, availability.startTime.hour, availability.startTime.minute);
      final dayEnd = DateTime(date.year, date.month, date.day, availability.endTime.hour, availability.endTime.minute);
      return [
        ScheduleSlot(
          startTime: dayStart,
          endTime: dayEnd,
          type: ScheduleSlotType.blocked,
          label: 'Dia Não Trabalhado',
          blockReason: 'Folga Semanal',
        ),
      ];
    }

    final startHour = availability.startTime.hour;
    final endHour = availability.endTime.hour;

    for (var hour = startHour; hour < endHour; hour++) {
      final slotStart = DateTime(date.year, date.month, date.day, hour, 0);
      final slotEnd = DateTime(date.year, date.month, date.day, hour + 1, 0);

      // 1. Checar se há bloqueios de disponibilidade (Férias, Folga, etc.)
      final matchingBlock = blocks.firstWhere(
        (b) => b.overlapsWith(slotStart) || b.overlapsWith(slotEnd.subtract(const Duration(seconds: 1))),
        orElse: () => ScheduleBlock(
          id: '',
          userId: '',
          startDateTime: DateTime.fromMillisecondsSinceEpoch(0),
          endDateTime: DateTime.fromMillisecondsSinceEpoch(0),
          reason: ScheduleBlockReason.indisponivel,
        ),
      );

      if (matchingBlock.id.isNotEmpty) {
        slots.add(ScheduleSlot(
          startTime: slotStart,
          endTime: slotEnd,
          type: ScheduleSlotType.blocked,
          label: matchingBlock.reason.displayName,
          blockReason: matchingBlock.reason.displayName,
        ));
        continue;
      }

      // 2. Checar se está dentro do horário de almoço
      if (hour >= availability.lunchStart.hour && hour < availability.lunchEnd.hour) {
        slots.add(ScheduleSlot(
          startTime: slotStart,
          endTime: slotEnd,
          type: ScheduleSlotType.lunch,
          label: 'Almoço',
        ));
        continue;
      }

      // 3. Checar se há OS atribuída/aceita/em andamento nesse horário
      final matchingOrder = orders.firstWhere(
        (o) {
          if (o.dataPrevista == null) return false;
          final orderStart = o.dataPrevista!;
          final orderEnd = orderStart.add(const Duration(hours: 1)); // Padrão 1 hora
          return (slotStart.isAfter(orderStart.subtract(const Duration(minutes: 1))) &&
                  slotStart.isBefore(orderEnd)) ||
              (orderStart.year == slotStart.year &&
                  orderStart.month == slotStart.month &&
                  orderStart.day == slotStart.day &&
                  orderStart.hour == slotStart.hour);
        },
        orElse: () => Order(
          id: '',
          cliente: Cliente(id: '', nome: ''),
          equipamento: Equipamento(id: '', nome: '', codigo: '', qrCode: ''),
          checklist: Checklist(id: '', nome: '', itens: const []),
          dataCriacao: DateTime.now(),
          status: '',
          priority: '',
          orderType: '',
        ),
      );

      if (matchingOrder.id.isNotEmpty) {
        slots.add(ScheduleSlot(
          startTime: slotStart,
          endTime: slotEnd,
          type: ScheduleSlotType.serviceOrder,
          label: 'OS #${matchingOrder.id.length > 5 ? matchingOrder.id.substring(matchingOrder.id.length - 5).toUpperCase() : matchingOrder.id} - ${matchingOrder.equipamento.nome}',
          orderId: matchingOrder.id,
        ));
        continue;
      }

      // 4. Se nada impediu, o horário é Livre
      slots.add(ScheduleSlot(
        startTime: slotStart,
        endTime: slotEnd,
        type: ScheduleSlotType.free,
        label: 'Livre',
      ));
    }

    return slots;
  }

  /// Retorna o texto formatado do status e próximo horário livre do técnico para o Gerente.
  static String getNextFreeSlotText({
    required DateTime now,
    required TechnicianAvailability availability,
    required List<ScheduleBlock> blocks,
    required List<Order> orders,
  }) {
    // 1. Checar se o dia é folga
    if (!availability.workDays.contains(now.weekday)) {
      return 'Folga hoje';
    }

    final slots = calculateDailySlots(
      date: now,
      availability: availability,
      blocks: blocks,
      orders: orders,
    );

    // Checar se agora está num slot livre
    final currentSlot = slots.firstWhere(
      (s) => now.isAfter(s.startTime.subtract(const Duration(seconds: 1))) && now.isBefore(s.endTime),
      orElse: () => ScheduleSlot(
        startTime: now,
        endTime: now,
        type: ScheduleSlotType.free,
        label: 'Livre agora',
      ),
    );

    if (currentSlot.isFree) {
      return 'Livre agora';
    }

    // Se estiver ocupado/em almoço/bloqueado, encontrar o próximo slot livre
    final nextFree = slots.firstWhere(
      (s) => s.isFree && s.startTime.isAfter(now),
      orElse: () => ScheduleSlot(
        startTime: DateTime(now.year, now.month, now.day, availability.endTime.hour, availability.endTime.minute),
        endTime: DateTime(now.year, now.month, now.day, availability.endTime.hour, availability.endTime.minute),
        type: ScheduleSlotType.free,
        label: 'Sem horários livres hoje',
      ),
    );

    if (nextFree.label == 'Sem horários livres hoje') {
      return 'Sem horários livres hoje';
    }

    final hourStr = '${nextFree.startTime.hour.toString().padLeft(2, '0')}:${nextFree.startTime.minute.toString().padLeft(2, '0')}';
    return 'Livre às $hourStr';
  }
}
