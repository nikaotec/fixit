import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../../services/firestore_technician_service.dart';
import '../../models/technician.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../widgets/technician_status_card.dart';
import '../widgets/action_button.dart';

class AssignOrderScreen extends StatefulWidget {
  final String orderId;

  const AssignOrderScreen({super.key, required this.orderId});

  @override
  State<AssignOrderScreen> createState() => _AssignOrderScreenState();
}

class _AssignOrderScreenState extends State<AssignOrderScreen> {
  bool _isLoading = true;
  List<Technician> _technicians = [];
  String? _selectedTechnicianId;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadTechnicians();
  }

  Future<void> _loadTechnicians() async {
    try {
      final list = await FirestoreTechnicianService.getAll();
      if (mounted) {
        setState(() {
          _technicians = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = context.watch<ScheduleProvider>();

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Atribuir Técnico'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SELEÇÃO DE TÉCNICO',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Confira a disponibilidade e o próximo horário livre dos técnicos:',
                style: AppTypography.bodyTextSmall.copyWith(color: AppColors.slate400),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        itemCount: _technicians.length,
                        itemBuilder: (context, index) {
                          final tech = _technicians[index];

                          // Mapeamento de status visual
                          Color statusColor;
                          String statusText;
                          String nextFreeText;

                          if (tech.status == TechnicianStatus.busy) {
                            statusColor = AppColors.warning;
                            statusText = 'Em atendimento';
                            nextFreeText = 'Disponível às 16:30';
                          } else if (tech.status == TechnicianStatus.offline) {
                            statusColor = AppColors.danger;
                            statusText = 'Indisponível / Folga';
                            nextFreeText = 'Indisponível hoje';
                          } else {
                            statusColor = AppColors.success;
                            statusText = 'Disponível';
                            nextFreeText = 'Livre agora';
                          }

                          return TechnicianStatusCard(
                            name: tech.name,
                            avatarUrl: tech.avatarUrl,
                            statusText: statusText,
                            statusColor: statusColor,
                            nextFreeText: nextFreeText,
                            isSelected: _selectedTechnicianId == tech.id,
                            onTap: () {
                              setState(() {
                                _selectedTechnicianId = tech.id;
                              });
                            },
                          );
                        },
                      ),
              ),

              if (_selectedTechnicianId != null) ...[
                const SizedBox(height: 12),
                ActionButton(
                  label: 'Confirmar Atribuição',
                  showChevrons: true,
                  onPressed: () async {
                    await scheduleProvider.assignOrder(
                      widget.orderId,
                      _selectedTechnicianId!,
                      _selectedDate,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('OS atribuída com sucesso! Notificação enviada ao técnico.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                      Navigator.pop(context, true);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
