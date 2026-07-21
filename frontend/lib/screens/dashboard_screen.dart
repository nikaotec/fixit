import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_sidebar.dart';
import '../presentation/widgets/voice_command_handler.dart';
import 'service_orders_screen.dart';
import 'menu_screen.dart';
import 'notifications_screen.dart';
import 'profile/user_profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ServiceOrdersScreenState> _ordersKey = GlobalKey<ServiceOrdersScreenState>();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDark ? AppColors.backgroundDarkTheme : AppColors.backgroundLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.borderDefaultDark : AppColors.borderLight;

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
          final isDesktop = constraints.maxWidth >= 800;

          if (isDesktop) {
            return _buildDesktopLayout(
              backgroundColor,
              surfaceColor,
              borderColor,
              isDark,
              l10n,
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
  ) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Row(
        children: [
          ResponsiveSidebar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
          ),
          Expanded(
            child: Column(
              children: [
                _buildDesktopHeader(surfaceColor, borderColor, isDark, l10n),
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
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          Row(
            children: [
              // Search Bar Mockup
              Container(
                width: 240,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.inputBackgroundDark : AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      size: 20,
                      color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search...',
                      style: TextStyle(
                        color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Icon(Icons.help_outline, color: isDark ? Colors.white : Colors.black),
              const SizedBox(width: 16),
              Icon(Icons.notifications_none, color: isDark ? Colors.white : Colors.black),
              const SizedBox(width: 24),
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.secondary,
                child: Text(
                  'AD',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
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
          child: _buildIndexedStack(),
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
            Icon(icon, color: color, size: 24),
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
