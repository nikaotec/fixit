import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../l10n/app_localizations.dart';

import '../../models/user_profile.dart';
import '../../providers/user_provider.dart';
import '../../services/firestore_profile_service.dart';
import '../../services/expert_score_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/neumorphic_container.dart';
import '../../widgets/neumorphic_button.dart';
import '../premium_paywall_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FirestoreProfileService _profileService = FirestoreProfileService();

  UserProfileModel? _profile;
  Map<String, dynamic>? _expertStats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.id != null) {
        final profile = await _profileService.getProfile(userProvider.id!);
        final stats = await ExpertScoreService.getTechnicianStats(
          userProvider.id!,
        );

        setState(() {
          _profile = profile;
          _expertStats = stats;
        });
      }
    } catch (e) {
      print('Failed to load profile data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? AppColors.backgroundDarkTheme
        : AppColors.backgroundLight;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.myProfessionalProfile,
          style: AppTypography.headline3.copyWith(
            color: textColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) {
            // Check if we can pop
            final canPop = GoRouter.of(context).canPop();
            if (canPop) {
              return IconButton(
                icon: Icon(Icons.arrow_back_ios_new, color: textColor),
                onPressed: () => context.pop(),
              );
            } else {
              // Fallback to drawer or close icon if opened as a root level
              return IconButton(
                icon: Icon(Icons.menu, color: textColor),
                onPressed: () => Scaffold.of(context).openDrawer(),
              );
            }
          },
        ),
        actions: [
          if (_profile != null)
            IconButton(
              icon: Icon(Icons.edit, color: AppColors.primary),
              onPressed: () async {
                final result = await context.push(
                  '/edit-profile',
                  extra: _profile,
                );
                if (result == true) {
                  _loadData();
                }
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _profile == null
          ? _buildErrorState(textColor)
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(isDark, textColor),
                    const SizedBox(height: 16),
                    _buildSubscriptionBadge(isDark),
                    const SizedBox(height: 16),
                    _buildExpertScorePanel(isDark, textColor),
                    const SizedBox(height: 16),
                    _buildBioSection(isDark, textColor),
                    const SizedBox(height: 16),
                    _buildSpecialtiesSection(isDark, textColor),
                    const SizedBox(height: 16),
                    const SizedBox(height: 16),
                    _buildAppSettingsSection(isDark, textColor),
                    const SizedBox(height: 16),
                    _buildBrandingPanel(isDark, textColor),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildErrorState(Color textColor) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.errorLoadingProfile,
            style: AppTypography.bodyText.copyWith(color: textColor),
          ),
          const SizedBox(height: 16),
          NeumorphicButton(
            onPressed: _loadData,
            isPrimary: true,
            child: Text(
              AppLocalizations.of(context)!.tryAgain,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark, Color textColor) {
    final surfaceColor = isDark
        ? AppColors.surfaceDarkTheme
        : AppColors.surfaceLight;
    return NeumorphicContainer(
      color: surfaceColor,
      borderRadius: 16,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage:
                _profile!.photoUrl != null && _profile!.photoUrl!.isNotEmpty
                ? NetworkImage(_profile!.photoUrl!)
                : null,
            child: _profile!.photoUrl == null || _profile!.photoUrl!.isEmpty
                ? Text(
                    _profile!.name.isNotEmpty
                        ? _profile!.name[0].toUpperCase()
                        : 'U',
                    style: AppTypography.headline1.copyWith(
                      color: AppColors.primary,
                      fontSize: 36,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            _profile!.name,
            style: AppTypography.headline2.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _profile!.email,
            style: AppTypography.caption.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionBadge(bool isDark) {
    Color badgeColor;
    String badgeText;
    IconData badgeIcon;

    switch (_profile!.subscriptionType) {
      case SubscriptionType.pro:
        badgeColor = AppColors.primary;
        badgeText = 'Plano PRO';
        badgeIcon = Icons.star;
        break;
      case SubscriptionType.business:
        badgeColor = AppColors.warning;
        badgeText = 'Plano Business';
        badgeIcon = Icons.business_center;
        break;
      case SubscriptionType.free:
        badgeColor = AppColors.slate500;
        badgeText = 'Plano Gratuito';
        badgeIcon = Icons.check_circle_outline;
        break;
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PremiumPaywallScreen()),
        ).then((_) => _loadData());
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(badgeIcon, color: badgeColor, size: 20),
            const SizedBox(width: 8),
            Text(
              badgeText.toUpperCase(),
              style: AppTypography.bodyText.copyWith(
                color: badgeColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpertScorePanel(bool isDark, Color textColor) {
    final surfaceColor = isDark
        ? AppColors.surfaceDarkTheme
        : AppColors.surfaceLight;
    final totalOS = _expertStats?['totalCompleted'] ?? 0;
    final badgesRaw = _expertStats?['awardedBadges'];
    final badges = badgesRaw is List 
        ? badgesRaw.map((b) => b.toString()).toList() 
        : <String>[];

    return NeumorphicContainer(
      color: surfaceColor,
      borderRadius: 16,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium, color: AppColors.warning, size: 24),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.expertScoreTitle,
                style: AppTypography.headline3.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatColumn(
                'OS Concluídas',
                totalOS.toString(),
                AppColors.primary,
                isDark,
              ),
              _buildStatColumn(
                'Avaliação',
                _profile!.rating > 0
                    ? _profile!.rating.toStringAsFixed(1)
                    : '-',
                AppColors.warning,
                isDark,
              ),
              _buildStatColumn(
                'Nível',
                (totalOS ~/ 50 + 1).toString(),
                AppColors.success,
                isDark,
              ),
            ],
          ),
          if (badges.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.officialAchievements,
              style: AppTypography.caption.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: badges.map((badge) {
                return Chip(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                  label: Text(
                    badge,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  avatar: const Icon(
                    Icons.verified,
                    color: AppColors.primary,
                    size: 16,
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatColumn(
    String label,
    String value,
    Color valueColor,
    bool isDark,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.headline1.copyWith(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.slate500,
          ),
        ),
      ],
    );
  }

  Widget _buildBioSection(bool isDark, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Sobre Mim', textColor),
        NeumorphicContainer(
          color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
          borderRadius: 12,
          padding: const EdgeInsets.all(16),
          child: _profile!.bio.isNotEmpty
              ? Text(
                  _profile!.bio,
                  style: AppTypography.bodyText.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                )
              : Text(
                  AppLocalizations.of(context)!.addBioPlaceholder,
                  style: AppTypography.bodyText.copyWith(
                    color: AppColors.slate400,
                    fontStyle: FontStyle.italic,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSpecialtiesSection(bool isDark, Color textColor) {
    if (_profile!.specialties.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Especialidades', textColor),
          Padding(
            padding: const EdgeInsets.only(left: 4.0),
            child: Text(
              AppLocalizations.of(context)!.noSpecialtiesAdded,
              style: AppTypography.caption.copyWith(color: AppColors.slate400),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Especialidades', textColor),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _profile!.specialties.map((specialty) {
            return Chip(
              backgroundColor: isDark
                  ? AppColors.surfaceDarkTheme
                  : AppColors.surfaceLight,
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
              label: Text(
                specialty,
                style: AppTypography.caption.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCertificationsSection(bool isDark, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectionTitle('Certificações', textColor),
            IconButton(
              icon: Icon(Icons.add_circle, color: AppColors.primary),
              onPressed: () {
                // TODO: Implement image upload for certs
              },
            ),
          ],
        ),
        if (_profile!.certifications.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              AppLocalizations.of(context)!.noCertificatesAdded,
              style: AppTypography.caption.copyWith(color: AppColors.slate400),
            ),
          )
        else
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _profile!.certifications.length,
              itemBuilder: (context, index) {
                final url = _profile!.certifications[index];
                return Stack(
                  children: [
                    Container(
                      width: 120,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: NetworkImage(url),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 4,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.backgroundDark.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          color: AppColors.success,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildBrandingPanel(bool isDark, Color textColor) {
    final bool isPro =
        _profile!.subscriptionType == SubscriptionType.pro ||
        _profile!.subscriptionType == SubscriptionType.business;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Sua Marca', textColor),
        NeumorphicContainer(
          color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
          borderRadius: 12,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (!isPro) ...[
                Icon(Icons.lock, color: AppColors.slate400, size: 32),
                const SizedBox(height: 12),
                Text(
                  AppLocalizations.of(context)!.upgradeProForLogo,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
                const SizedBox(height: 16),
                NeumorphicButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PremiumPaywallScreen(),
                      ),
                    ).then((_) => _loadData());
                  },
                  isPrimary: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.workspace_premium, color: AppColors.warning),
                      SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context)!.checkPlans,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // PRO State
                _profile!.customLogoUrl != null &&
                        _profile!.customLogoUrl!.isNotEmpty
                    ? Image.network(_profile!.customLogoUrl!, height: 80)
                    : Icon(Icons.image, size: 64, color: AppColors.slate300),
                const SizedBox(height: 16),
                NeumorphicButton(
                  onPressed: () {},
                  isPrimary: true,
                  child: Text(
                    _profile!.customLogoUrl != null
                        ? AppLocalizations.of(context)!.changeLogo
                        : AppLocalizations.of(context)!.addLogo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppSettingsSection(bool isDark, Color textColor) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentLanguage = userProvider.locale.languageCode;

    final languageLabels = {
      'pt': 'Português',
      'en': 'English',
      'es': 'Español',
      'fr': 'Français',
      'it': 'Italiano',
      'de': 'Deutsch',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(AppLocalizations.of(context)!.settings, textColor),
        NeumorphicContainer(
          color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                Icons.language,
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.language,
                  style: AppTypography.bodyText.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              DropdownButton<String>(
                value: languageLabels.containsKey(currentLanguage)
                    ? currentLanguage
                    : 'pt',
                underline: const SizedBox(),
                dropdownColor:
                    isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
                style: AppTypography.bodyText.copyWith(color: textColor),
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
                items: languageLabels.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: (String? newLanguage) {
                  if (newLanguage != null) {
                    userProvider.setLocale(Locale(newLanguage));
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: AppTypography.headline3.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
