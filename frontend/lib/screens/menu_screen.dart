import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../l10n/app_localizations.dart';
import 'clients_list_screen.dart';
import 'checklist_templates_screen.dart';
import 'technicians_screen.dart';
import 'inventory_screen.dart';
import 'technician_dashboard_screen.dart';
import '../presentation/widgets/voice_command_handler.dart';
import '../../presentation/widgets/glass_card.dart';
import '../../presentation/widgets/animated_list_item.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final backgroundColor = AppColors.backgroundLight;
    final textColor = Colors.white;

    return VoiceCommandHandler(
      commands: {
        l10n.clients: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientsListScreen()));
        },
        'clientes': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientsListScreen()));
        },
        l10n.techniciansLabel: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const TechniciansScreen()));
        },
        'técnicos': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const TechniciansScreen()));
        },
        'tecnicos': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const TechniciansScreen()));
        },
        l10n.checklistTemplates: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ChecklistTemplatesScreen()));
        },
        'templates': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ChecklistTemplatesScreen()));
        },
        'checklist': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ChecklistTemplatesScreen()));
        },
        l10n.inventoryTab: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen()));
        },
        'estoque': () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen()));
        },
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(l10n.menu),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.adminModules,
                style: AppTypography.subtitle1.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  AnimatedListItem(
                    index: 0,
                    child: _buildMenuCard(
                      context: context,
                      title: 'Agenda',
                      icon: Icons.calendar_month_outlined,
                      isDark: isDark,
                      onTap: () {
                        context.push('/agenda');
                      },
                    ),
                  ),
                  AnimatedListItem(
                    index: 1,
                    child: _buildMenuCard(
                      context: context,
                      title: l10n.clients,
                      icon: Icons.people_outline,
                      isDark: isDark,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ClientsListScreen()),
                        );
                      },
                    ),
                  ),
                  AnimatedListItem(
                    index: 1,
                    child: _buildMenuCard(
                      context: context,
                      title: l10n.techniciansLabel,
                      icon: Icons.engineering_outlined,
                      isDark: isDark,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TechniciansScreen()),
                        );
                      },
                    ),
                  ),
                  AnimatedListItem(
                    index: 2,
                    child: _buildMenuCard(
                      context: context,
                      title: l10n.checklistTemplates,
                      icon: Icons.rule_outlined,
                      isDark: isDark,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ChecklistTemplatesScreen()),
                        );
                      },
                    ),
                  ),
                  AnimatedListItem(
                    index: 3,
                    child: _buildMenuCard(
                      context: context,
                      title: l10n.inventoryTab,
                      icon: Icons.precision_manufacturing_outlined,
                      isDark: isDark,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const InventoryScreen()),
                        );
                      },
                    ),
                  ),
                  AnimatedListItem(
                    index: 4,
                    child: _buildMenuCard(
                      context: context,
                      title: 'Painel do Técnico',
                      icon: Icons.dashboard_customize_outlined,
                      isDark: isDark,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TechnicianDashboardScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _buildMenuCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final textColor = Colors.white;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 32),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.bodyTextSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
