import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../services/firestore_notification_service.dart';

class ResponsiveSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool isCompact;
  final VoidCallback? onToggleCompact;

  const ResponsiveSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.isCompact = false,
    this.onToggleCompact,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor =
        isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.borderDefaultDark : AppColors.borderLight;
    final activeColor = AppColors.primary;
    final activeBgColor = activeColor.withValues(alpha: 0.15);
    final inactiveColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final sidebarWidth = isCompact ? 72.0 : 240.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          right: BorderSide(color: borderColor),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          // Header / Logo
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 12 : 20,
              vertical: 20,
            ),
            child: Row(
              mainAxisAlignment: isCompact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.build_circle,
                      color: isDark ? Colors.white : Colors.black,
                      size: 28,
                    ),
                    if (!isCompact) ...[
                      const SizedBox(width: 10),
                      Text(
                        'Fixit',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ],
                ),
                if (onToggleCompact != null && !isCompact)
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Colors.white70),
                    onPressed: onToggleCompact,
                    tooltip: 'Recolher menu',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
          ),
          if (onToggleCompact != null && isCompact)
            IconButton(
              icon: const Icon(Icons.chevron_right, color: Colors.white70),
              onPressed: onToggleCompact,
              tooltip: 'Expandir menu',
            ),
          const SizedBox(height: 8),
          // Navigation Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 12),
              children: [
                _buildSidebarItem(
                  index: 0,
                  icon: Icons.assignment_outlined,
                  label: l10n.ordersTab,
                  isSelected: selectedIndex == 0,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  isCompact: isCompact,
                  onTap: () => onDestinationSelected(0),
                ),
                _buildSidebarItem(
                  index: 1,
                  icon: Icons.grid_view,
                  label: l10n.menu,
                  isSelected: selectedIndex == 1,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  isCompact: isCompact,
                  onTap: () => onDestinationSelected(1),
                ),
                _buildSidebarItem(
                  index: 2,
                  icon: Icons.notifications_none,
                  label: l10n.notificationsTab,
                  isSelected: selectedIndex == 2,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  isCompact: isCompact,
                  onTap: () => onDestinationSelected(2),
                ),
                _buildSidebarItem(
                  index: 3,
                  icon: Icons.person_outline,
                  label: l10n.profileTab,
                  isSelected: selectedIndex == 3,
                  activeColor: activeColor,
                  activeBgColor: activeBgColor,
                  inactiveColor: inactiveColor,
                  isCompact: isCompact,
                  onTap: () => onDestinationSelected(3),
                ),
              ],
            ),
          ),
          // Footer
          if (!isCompact)
            Padding(
              padding: const EdgeInsets.all(20),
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
    required int index,
    required IconData icon,
    required String label,
    required bool isSelected,
    required Color activeColor,
    required Color activeBgColor,
    required Color inactiveColor,
    required bool isCompact,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? activeColor : inactiveColor;
    final bgColor = isSelected ? activeBgColor : Colors.transparent;
    final fontWeight = isSelected ? FontWeight.w600 : FontWeight.w500;

    Widget buildIcon() {
      if (index == 2) {
        return StreamBuilder<int>(
          stream: FirestoreNotificationService.streamUnreadCount(),
          builder: (context, snapshot) {
            final unreadCount = snapshot.data ?? 0;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 22),
                if (unreadCount > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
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
      return Icon(icon, color: color, size: 22);
    }

    if (isCompact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Tooltip(
          message: label,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: activeColor.withValues(alpha: 0.3), width: 1)
                    : null,
              ),
              child: Center(child: buildIcon()),
            ),
          ),
        ),
      );
    }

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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              buildIcon(),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: fontWeight,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (index == 2)
                StreamBuilder<int>(
                  stream: FirestoreNotificationService.streamUnreadCount(),
                  builder: (context, snapshot) {
                    final unreadCount = snapshot.data ?? 0;
                    if (unreadCount == 0) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
