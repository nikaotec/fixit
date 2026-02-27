import 'package:flutter/material.dart';

const double _tabletBreakpoint = 600.0;

class AdaptiveScaffold extends StatelessWidget {
  final Widget masterPane;
  final Widget? detailPane;
  final Widget? detailPlaceholder;

  const AdaptiveScaffold({
    super.key,
    required this.masterPane,
    this.detailPane,
    this.detailPlaceholder,
  });

  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= _tabletBreakpoint;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _tabletBreakpoint) {
          return _buildTabletLayout(context);
        }
        return masterPane;
      },
    );
  }

  Widget _buildTabletLayout(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        SizedBox(width: 380, child: masterPane),
        VerticalDivider(
          width: 1,
          thickness: 1,
          color: isDark ? const Color(0xFF2A2A35) : const Color(0xFFE2E8F0),
        ),
        Expanded(
          child: detailPane ?? detailPlaceholder ?? _defaultPlaceholder(isDark),
        ),
      ],
    );
  }

  Widget _defaultPlaceholder(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 64,
            color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
          ),
          const SizedBox(height: 16),
          Text(
            'Selecione uma ordem',
            style: TextStyle(
              fontSize: 16,
              color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
