import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../l10n/app_localizations.dart';

class ResponsiveSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const ResponsiveSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor =
        isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.borderDefaultDark : AppColors.borderLight;
    final activeColor =
        isDark ? AppColors.secondary : AppColors.secondary; // Lime Green
    final activeBgColor = activeColor.withValues(alpha: 0.15);
    final inactiveColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          right: BorderSide(color: borderColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header / Logo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Row(
              children: [
                Icon(
                  Icons.build_circle,
                  color: isDark ? Colors.white : Colors.black,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Text(
                  'Fixit',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Navigation Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildSidebarItem(
                  icon: Icons.assignment_outlined,
                  label: l10n.ordersTab,
                  isSelected: selectedIndex == 0,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  onTap: () => onDestinationSelected(0),
                ),
                _buildSidebarItem(
                  icon: Icons.grid_view,
                  label: l10n.menu,
                  isSelected: selectedIndex == 1,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  onTap: () => onDestinationSelected(1),
                ),
                _buildSidebarItem(
                  icon: Icons.notifications_none,
                  label: l10n.notificationsTab,
                  isSelected: selectedIndex == 2,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  onTap: () => onDestinationSelected(2),
                ),
                _buildSidebarItem(
                  icon: Icons.person_outline,
                  label: l10n.profileTab,
                  isSelected: selectedIndex == 3,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  onTap: () => onDestinationSelected(3),
                ),
              ],
            ),
          ),
          // Footer
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'v1.0.0',
              style: TextStyle(
                color: inactiveColor,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required Color activeColor,
    required Color activeBgColor,
    required Color inactiveColor,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? activeColor : inactiveColor;
    final bgColor = isSelected ? activeBgColor : Colors.transparent;
    final fontWeight = isSelected ? FontWeight.w600 : FontWeight.w500;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: fontWeight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
