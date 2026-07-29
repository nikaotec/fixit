import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../providers/schedule_provider.dart';
import '../../domain/entities/technician_availability.dart';
import '../../domain/entities/schedule_block.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../widgets/glass_card.dart';
import '../widgets/action_button.dart';

class AvailabilityConfigScreen extends StatefulWidget {
  const AvailabilityConfigScreen({super.key});

  @override
  State<AvailabilityConfigScreen> createState() => _AvailabilityConfigScreenState();
}

class _AvailabilityConfigScreenState extends State<AvailabilityConfigScreen> {
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late TimeOfDay _lunchStart;
  late TimeOfDay _lunchEnd;
  late List<int> _workDays;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ScheduleProvider>();
    final config = provider.availability;

    _startTime = config.startTime;
    _endTime = config.endTime;
    _lunchStart = config.lunchStart;
    _lunchEnd = config.lunchEnd;
    _workDays = List.from(config.workDays);
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final scheduleProvider = context.watch<ScheduleProvider>();
    final userId = (userProvider.id != null && userProvider.id!.isNotEmpty)
        ? userProvider.id!
        : 'default_tech';

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Configurar Horários'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'JORNADA DE TRABALHO',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),

              // Horários de entrada e saída
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildTimePickerRow('Horário Inicial', _startTime, (newTime) {
                      setState(() => _startTime = newTime);
                    }),
                    const Divider(color: Color(0x14FFFFFF)),
                    _buildTimePickerRow('Horário Final', _endTime, (newTime) {
                      setState(() => _endTime = newTime);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'INTERVALO DE ALMOÇO',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),

              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildTimePickerRow('Início do Almoço', _lunchStart, (newTime) {
                      setState(() => _lunchStart = newTime);
                    }),
                    const Divider(color: Color(0x14FFFFFF)),
                    _buildTimePickerRow('Fim do Almoço', _lunchEnd, (newTime) {
                      setState(() => _lunchEnd = newTime);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'DIAS DA SEMANA TRABALHADOS',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),

              _buildWorkDaysSelector(),
              const SizedBox(height: 24),

              ActionButton(
                label: 'Salvar Configurações',
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final activeUserId = userId.isNotEmpty ? userId : scheduleProvider.availability.userId;
                  final newConfig = TechnicianAvailability(
                    userId: activeUserId,
                    startTime: _startTime,
                    endTime: _endTime,
                    lunchStart: _lunchStart,
                    lunchEnd: _lunchEnd,
                    workDays: _workDays,
                  );
                  await scheduleProvider.saveAvailability(newConfig);
                  if (mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Configurações salvas com sucesso!'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                    navigator.pop();
                  }
                },
              ),
              const SizedBox(height: 32),

              // Seção de Bloqueios
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'BLOQUEIOS E AUSÊNCIAS',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: AppColors.primary),
                    onPressed: () => _showAddBlockDialog(context, scheduleProvider, userId),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _buildBlocksList(scheduleProvider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimePickerRow(String label, TimeOfDay time, Function(TimeOfDay) onSelect) {
    final formatted =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        GestureDetector(
          onTap: () async {
            final picked = await showTimePicker(context: context, initialTime: time);
            if (picked != null) onSelect(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary),
            ),
            child: Text(formatted,
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkDaysSelector() {
    final days = [
      {'id': 1, 'name': 'Seg'},
      {'id': 2, 'name': 'Ter'},
      {'id': 3, 'name': 'Qua'},
      {'id': 4, 'name': 'Qui'},
      {'id': 5, 'name': 'Sex'},
      {'id': 6, 'name': 'Sáb'},
      {'id': 7, 'name': 'Dom'},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: days.map((d) {
        final id = d['id'] as int;
        final isSelected = _workDays.contains(id);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _workDays.remove(id);
              } else {
                _workDays.add(id);
              }
            });
          },
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : const Color(0x0DFFFFFF),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primary : const Color(0x14FFFFFF),
              ),
            ),
            child: Center(
              child: Text(
                d['name'] as String,
                style: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBlocksList(ScheduleProvider provider) {
    if (provider.blocks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text('Nenhum bloqueio cadastrado.',
            style: TextStyle(color: AppColors.slate400, fontSize: 13)),
      );
    }

    return Column(
      children: provider.blocks.map((block) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.block, color: AppColors.danger, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(block.reason.displayName,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold)),
                      Text(
                        '${block.startDateTime.day}/${block.startDateTime.month} - ${block.endDateTime.day}/${block.endDateTime.month}',
                        style: const TextStyle(color: AppColors.slate400, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                  onPressed: () => provider.deleteBlock(block.id),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showAddBlockDialog(BuildContext context, ScheduleProvider provider, String userId) {
    ScheduleBlockReason selectedReason = ScheduleBlockReason.indisponivel;
    DateTime startDate = DateTime.now();
    DateTime endDate = DateTime.now().add(const Duration(days: 1));

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceDarkTheme,
              title: const Text('Novo Bloqueio de Agenda', style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MOTIVO DO BLOQUEIO',
                      style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  DropdownButton<ScheduleBlockReason>(
                    value: selectedReason,
                    dropdownColor: AppColors.surfaceDarkTheme,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white),
                    items: ScheduleBlockReason.values.map((r) {
                      return DropdownMenuItem(value: r, child: Text(r.displayName));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => selectedReason = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: AppColors.slate400)),
                ),
                TextButton(
                  onPressed: () {
                    final block = ScheduleBlock(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      userId: userId,
                      startDateTime: startDate,
                      endDateTime: endDate,
                      reason: selectedReason,
                    );
                    provider.addBlock(block);
                    Navigator.pop(context);
                  },
                  child: const Text('Salvar Bloqueio', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
