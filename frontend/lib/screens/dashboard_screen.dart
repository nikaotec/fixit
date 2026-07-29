import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_sidebar.dart';
import '../presentation/widgets/voice_command_handler.dart';
import '../../presentation/widgets/kpi_card.dart';
import '../../presentation/widgets/animated_list_item.dart';
import 'service_orders_screen.dart';
import 'menu_screen.dart';
import 'notifications_screen.dart';
import 'profile/user_profile_screen.dart';
import '../services/firestore_notification_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ServiceOrdersScreenState> _ordersKey = GlobalKey<ServiceOrdersScreenState>();

  @override
  void initState() {
    super.initState();
    FirestoreNotificationService.listenToUserNotifications();
  }

  @override
  void dispose() {
    FirestoreNotificationService.stopListening();
    super.dispose();
  }

  bool? _manualCompact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = AppColors.backgroundLight;
    final surfaceColor = AppColors.surfaceLight;
    final borderColor = AppColors.borderLight;

    return VoiceCommandHandler(
      commands: {
        l10n.ordersTab: () => setState(() => _selectedIndex = 0),
        'ordens': () => setState(() => _selectedIndex = 0),
        'menu': () => setState(() => _selectedIndex = 1),
        l10n.notificationsTab: () => setState(() => _selectedIndex = 2),
        'notificações': () => setState(() => _selectedIndex = 2),
        'notificacoes': () => setState(() => _selectedIndex = 2),
        l10n.profileTab: () => setState(() => _selectedIndex = 3),
        'perfil': () => setState(() => _selectedIndex = 3),
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTabletOrDesktop = constraints.maxWidth >= 650;
          final isCompact = _manualCompact ?? (constraints.maxWidth < 1100);

          if (isTabletOrDesktop) {
            return _buildDesktopLayout(
              backgroundColor,
              surfaceColor,
              borderColor,
              isDark,
              l10n,
              isCompact,
            );
          }

          return _buildMobileLayout(
            backgroundColor,
            surfaceColor,
            borderColor,
            isDark,
            l10n,
          );
        },
      ),
    );
  }

  Widget _buildDesktopLayout(
    Color backgroundColor,
    Color surfaceColor,
    Color borderColor,
    bool isDark,
    AppLocalizations l10n,
    bool isCompact,
  ) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Row(
        children: [
          ResponsiveSidebar(
            selectedIndex: _selectedIndex,
            isCompact: isCompact,
            onToggleCompact: () {
              setState(() {
                _manualCompact = !isCompact;
              });
            },
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(surfaceColor, borderColor, isDark, l10n),
                if (_selectedIndex == 0) _buildKpiGrid(l10n),
                Expanded(
                  child: OfflineBanner(
                    child: _buildIndexedStack(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopHeader(
    Color surfaceColor,
    Color borderColor,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final title = _getTitleForIndex(_selectedIndex, l10n);

    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Row(
            children: [
              // Search Bar Mockup
              Container(
                width: 240,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search...',
                      style: TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Icon(Icons.help_outline, color: Colors.white),
              const SizedBox(width: 16),
              Icon(Icons.notifications_none, color: Colors.white),
              const SizedBox(width: 24),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Text(
                    'AD',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(
    Color backgroundColor,
    Color surfaceColor,
    Color borderColor,
    bool isDark,
    AppLocalizations l10n,
  ) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: OfflineBanner(
          child: Column(
            children: [
              if (_selectedIndex == 0) _buildMobileHeader(l10n),
              if (_selectedIndex == 0) _buildKpiGrid(l10n),
              Expanded(child: _buildIndexedStack()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(
        context,
        isDark,
        surfaceColor,
        borderColor,
        l10n,
      ),
    );
  }

  Widget _buildMobileHeader(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Text(
                    'AD',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bem-vindo de volta,',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                  const Text(
                    'Admin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_none, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: AnimatedListItem(
              index: 0,
              child: KpiCard(
                icon: Icons.pending_actions,
                value: '12',
                label: 'Pendentes',
                accentColor: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: AnimatedListItem(
              index: 1,
              child: KpiCard(
                icon: Icons.check_circle_outline,
                value: '48',
                label: 'Concluídas',
                accentColor: Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndexedStack() {
    return IndexedStack(
      index: _selectedIndex,
      children: [
        // Tab 0 (Home / Orders)
        ServiceOrdersScreen(
          key: _ordersKey,
          isActive: _selectedIndex == 0,
        ),
        // Tab 1 (Menu - Auxiliares)
        const MenuScreen(),
        // Tab 2 (Notifications)
        const NotificationsScreen(),
        // Tab 3 (Settings / Profile)
        const UserProfileScreen(),
      ],
    );
  }

  String _getTitleForIndex(int index, AppLocalizations l10n) {
    switch (index) {
      case 0:
        return l10n.ordersTab;
      case 1:
        return l10n.menu;
      case 2:
        return l10n.notificationsTab;
      case 3:
        return l10n.profileTab;
      default:
        return '';
    }
  }

  Widget _buildBottomNavigationBar(
    BuildContext context,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    AppLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.assignment_outlined,
            l10n.ordersTab,
            _selectedIndex == 0,
            isDark,
            0,
          ),
          _buildNavItem(
            Icons.grid_view,
            l10n.menu,
            _selectedIndex == 1,
            isDark,
            1,
          ),
          _buildNavItem(
            Icons.notifications_none,
            l10n.notificationsTab,
            _selectedIndex == 2,
            isDark,
            2,
          ),
          _buildNavItem(
            Icons.person_outline,
            l10n.profileTab,
            _selectedIndex == 3,
            isDark,
            3,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isSelected,
    bool isDark,
    int index,
  ) {
    final activeColor = AppColors.primary;
    final inactiveColor = isDark ? AppColors.textSecondary : AppColors.textSecondary;
    final color = isSelected ? activeColor : inactiveColor;

    Widget iconWidget = Icon(icon, color: color, size: 24);

    if (index == 2) {
      iconWidget = StreamBuilder<int>(
        stream: FirestoreNotificationService.streamUnreadCount(),
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 24),
              if (count > 0)
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          );
        },
      );
    }

    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
