enum ScheduleSlotType {
  free,
  serviceOrder,
  lunch,
  blocked,
}

class ScheduleSlot {
  final DateTime startTime;
  final DateTime endTime;
  final ScheduleSlotType type;
  final String label;
  final String? orderId;
  final String? blockReason;

  const ScheduleSlot({
    required this.startTime,
    required this.endTime,
    required this.type,
    required this.label,
    this.orderId,
    this.blockReason,
  });

  bool get isFree => type == ScheduleSlotType.free;
  bool get isOccupied => type == ScheduleSlotType.serviceOrder;
  bool get isBlocked => type == ScheduleSlotType.blocked;
  bool get isLunch => type == ScheduleSlotType.lunch;
}
