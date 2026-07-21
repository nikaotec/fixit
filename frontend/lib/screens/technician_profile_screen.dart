import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/technician.dart';
import '../providers/user_provider.dart';
import '../services/firestore_technician_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/voice_suffix_icon.dart';

class TechnicianProfileScreen extends StatefulWidget {
  final Technician technician;
  final VoidCallback? onCall;
  final VoidCallback? onAssign;

  const TechnicianProfileScreen({
    super.key,
    required this.technician,
    this.onCall,
    this.onAssign,
  });

  @override
  State<TechnicianProfileScreen> createState() =>
      _TechnicianProfileScreenState();
}

class _TechnicianProfileScreenState extends State<TechnicianProfileScreen> {
  bool _isSubmitting = false;
  bool _isRefreshing = false;
  late Technician _tech;

  @override
  void initState() {
    super.initState();
    _tech = widget.technician;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.backgroundDarkTheme
        : AppColors.backgroundLight;
    final surface = isDark ? AppColors.surfaceDarkTheme : Colors.white;
    final border = isDark ? AppColors.borderDefaultDark : AppColors.borderLight;
    final text = isDark ? Colors.white : AppColors.textPrimary;
    final subtitle = isDark ? AppColors.slate300 : AppColors.slate600;

    final userProvider = Provider.of<UserProvider>(context);
    final isFavorite = userProvider.isTechnicianFavorite(_tech.id);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Perfil do Técnico'),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.star : Icons.star_border,
              color: isFavorite ? AppColors.warning : null,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              userProvider.toggleFavoriteTechnician(_tech.id);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NeumorphicContainer(
              padding: const EdgeInsets.all(20),
              color: surface,
              borderRadius: 20,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: _tech.status.color.withValues(alpha: 0.15),
                    backgroundImage: _tech.avatarUrl != null
                        ? NetworkImage(_tech.avatarUrl!)
                        : null,
                    child: _tech.avatarUrl == null
                        ? Text(
                            _tech.name.isNotEmpty ? _tech.name[0] : '?',
                            style: AppTypography.headline3.copyWith(
                              color: _tech.status.color,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _tech.name,
                    style: AppTypography.headline2.copyWith(
                      color: text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _tech.role,
                    style: AppTypography.bodyText.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_tech.email != null && _tech.email!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _tech.email!,
                      style: AppTypography.caption.copyWith(color: subtitle),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _StatusBadge(status: _tech.status),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildStatsCard(
              surface: surface,
              border: border,
              isDark: isDark,
              subtitle: subtitle,
            ),
            const SizedBox(height: 16),
            _buildGamificationSection(
              surface: surface,
              isDark: isDark,
              text: text,
              subtitle: subtitle,
            ),
            const SizedBox(height: 12),
            Text(
              '${_tech.reviewCount} avaliações registradas',
              style: AppTypography.caption.copyWith(color: subtitle),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'Ligar',
                    icon: Icons.call_outlined,
                    onTap: widget.onCall ?? () {},
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionButton(
                    label: 'Atribuir',
                    icon: Icons.assignment_turned_in_outlined,
                    onTap: widget.onAssign ?? () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ActionButton(
              label: 'Avaliar técnico',
              icon: Icons.rate_review_outlined,
              onTap: _openReviewSheet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard({
    required Color surface,
    required Color border,
    required bool isDark,
    required Color subtitle,
  }) {
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: surface,
      borderRadius: 16,
      child: Row(
        children: [
          _StatItem(
            label: 'Status',
            value: _tech.status.label,
            valueColor: _tech.status.color,
          ),
          _StatDivider(color: subtitle),
          _StatItem(
            label: 'Avaliação',
            value: _tech.rating > 0 ? _tech.rating.toStringAsFixed(1) : '-',
          ),
          _StatDivider(color: subtitle),
          _StatItem(label: 'Tarefas', value: _tech.completed.toString()),
        ],
      ),
    );
  }

  Future<void> _openReviewSheet() async {
    final controller = TextEditingController();
    double rating = 5;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final surface = isDark ? AppColors.surfaceDarkTheme : Colors.white;
        final border = isDark
            ? AppColors.borderDefaultDark
            : AppColors.borderLight;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              border: Border.all(color: border),
            ),
            child: StatefulBuilder(
              builder: (context, setSheetState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Avaliar técnico',
                      style: AppTypography.headline3.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RatingRow(
                      rating: rating,
                      onChanged: (value) => setSheetState(() => rating = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Deixe um comentário (opcional)',
                        suffixIcon: VoiceSuffixIcon(controller: controller),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ActionButton(
                      label: _isSubmitting ? 'Enviando...' : 'Enviar avaliação',
                      icon: Icons.check_circle_outline,
                      onTap: _isSubmitting
                          ? () {}
                          : () => _submitReview(rating, controller.text),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    controller.dispose();
  }

  Future<void> _submitReview(double rating, String comment) async {
    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);
    try {
      await FirestoreTechnicianService.submitReview(
        technicianId: _tech.id,
        rating: rating,
        comment: comment,
      );
      await _refreshTechnician();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avaliação enviada com sucesso')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erro ao enviar avaliação')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _refreshTechnician() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final list = await FirestoreTechnicianService.getAll();
      final updated = list.firstWhere(
        (item) => item.id == _tech.id,
        orElse: () => _tech,
      );
      if (!mounted) return;
      setState(() => _tech = updated);
    } catch (_) {
      // Keep current data if refresh fails.
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Widget _buildGamificationSection({
    required Color surface,
    required bool isDark,
    required Color text,
    required Color subtitle,
  }) {
    final xpForNextLevel = 500;
    final currentLevelXp = _tech.xp % xpForNextLevel;
    final progress = currentLevelXp / xpForNextLevel;

    return NeumorphicContainer(
      padding: const EdgeInsets.all(20),
      color: surface,
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nível ${_tech.level}',
                style: AppTypography.headline3.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$_tech.xp XP',
                style: AppTypography.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark
                  ? AppColors.backgroundDarkTheme
                  : Colors.grey[300],
              color: AppColors.primary,
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$currentLevelXp / $xpForNextLevel XP para o próximo nível',
            style: AppTypography.captionSmall.copyWith(color: subtitle),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(
            'Conquistas (${_tech.badges.length})',
            style: AppTypography.bodyText.copyWith(
              color: text,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (_tech.badges.isEmpty)
            Text(
              'Ainda não possui conquistas.',
              style: AppTypography.caption.copyWith(color: subtitle),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _tech.badges.map((badge) {
                IconData icon;
                Color color;
                String label;
                switch (badge) {
                  case 'first_10_ontime':
                    icon = Icons.timer;
                    color = AppColors.success;
                    label = 'Pontual';
                    break;
                  case '50_completed':
                    icon = Icons.check_circle;
                    color = AppColors.primary;
                    label = '+50 OS';
                    break;
                  case 'level_5_veteran':
                    icon = Icons.star;
                    color = AppColors.warning;
                    label = 'Nível 5+';
                    break;
                  default:
                    icon = Icons.emoji_events;
                    color = AppColors.slate400;
                    label = badge;
                }
                return Chip(
                  avatar: Icon(icon, color: Colors.white, size: 16),
                  label: Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                );
              }).toList(),
            ),
          const SizedBox(height: 16),
          _StatItem(
            label: 'OS Entregues no Prazo',
            value: _tech.onTimeExecutions.toString(),
            valueColor: AppColors.success,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: NeumorphicButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        isPrimary: true,
        borderRadius: 14,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.bodyText.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatItem({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitle = isDark ? AppColors.slate300 : AppColors.slate600;
    final text = isDark ? Colors.white : AppColors.textPrimary;
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: AppTypography.captionSmall.copyWith(color: subtitle),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.bodyText.copyWith(
              color: valueColor ?? text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  final Color color;

  const _StatDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: color.withValues(alpha: 0.2));
  }
}

class _StatusBadge extends StatelessWidget {
  final TechnicianStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: AppTypography.captionSmall.copyWith(
          color: status.color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final double rating;
  final ValueChanged<double> onChanged;

  const _RatingRow({required this.rating, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final value = index + 1;
        final selected = rating >= value;
        return SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              onChanged(value.toDouble());
            },
            icon: Icon(
              selected ? Icons.star : Icons.star_border,
              color: AppColors.warning,
            ),
          ),
        );
      }),
    );
  }
}
