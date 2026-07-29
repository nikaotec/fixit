import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../providers/user_provider.dart';
import '../services/firestore_technician_service.dart';
import '../models/technician.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/animated_list_item.dart';
import '../presentation/widgets/status_badge.dart' as widget_status;
import '../widgets/voice_suffix_icon.dart';
import 'technician_profile_screen.dart';

class TechniciansScreen extends StatefulWidget {
  final bool isSelectionMode;
  final String? selectedTechnicianId;

  const TechniciansScreen({
    super.key,
    this.isSelectionMode = false,
    this.selectedTechnicianId,
  });

  @override
  State<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends State<TechniciansScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _inputQuery = '';
  String _filter = 'all';
  bool _isLoading = false;
  String? _error;
  List<Technician> _technicians = [];
  List<Technician> _searchResults = [];
  List<Technician> _cachedFavorites = [];
  bool _isSearching = false;
  Timer? _debounce;
  UserProvider? _userProvider;

  @override
  void initState() {
    super.initState();
    _loadCachedFavorites();
    _loadTechnicians();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _userProvider = Provider.of<UserProvider>(context, listen: false);
      _userProvider?.addListener(_onFavoritesChanged);
    });
  }

  @override
  void dispose() {
    _userProvider?.removeListener(_onFavoritesChanged);
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      _loadTechnicians();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No longer need token check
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
    final favoriteIds = userProvider.favoriteTechnicianUids.toSet();
    final list = _filteredTechnicians(favoriteIds);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text(widget.isSelectionMode ? 'Selecionar Técnico' : 'Técnicos'),
        actions: widget.isSelectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Equipe técnica',
                        style: AppTypography.headline3.copyWith(
                          color: text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Busque por nome ou e-mail e favorite técnicos da plataforma.',
                        style: AppTypography.caption.copyWith(color: subtitle),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF141414) : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    '${_technicians.length} técnicos',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() => _inputQuery = value);
                final raw = value.trim();

                if (_debounce?.isActive ?? false) _debounce!.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  if (raw.isEmpty && _query.isNotEmpty) {
                    setState(() {
                      _query = '';
                      _isSearching = false;
                    });
                    _loadTechnicians();
                  } else if (raw.length >= 3 || raw.contains('@')) {
                    setState(() {
                      _query = raw;
                      _isSearching = true;
                    });
                    _searchTechnicians(raw);
                  }
                });
              },
              onSubmitted: (_) => _applySearch(),
              decoration: InputDecoration(
                hintText: 'Buscar por nome ou e-mail (mín. 3 letras)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VoiceSuffixIcon(controller: _searchController),
                    if (_inputQuery.trim().isNotEmpty)
                      IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _inputQuery = '';
                            _query = '';
                          });
                          _loadTechnicians();
                        },
                        tooltip: 'Limpar',
                        icon: const Icon(Icons.close),
                      ),
                    IconButton(
                      onPressed: _applySearch,
                      tooltip: 'Pesquisar',
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
                filled: true,
                fillColor: isDark ? AppColors.slate800 : AppColors.slate50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          _buildFilters(isDark),
          const SizedBox(height: 4),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadTechnicians,
              child: _buildBody(
                list: list,
                isDark: isDark,
                surface: surface,
                border: border,
                text: text,
                subtitle: subtitle,
                favoriteIds: favoriteIds,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(bool isDark) {
    final filters = const [
      _FilterItem(label: 'Todos', value: 'all'),
      _FilterItem(label: 'Favoritos (global)', value: 'favorites'),
      _FilterItem(label: 'Disponível', value: 'available'),
      _FilterItem(label: 'Ocupado', value: 'busy'),
      _FilterItem(label: 'Offline', value: 'offline'),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, index) {
          final item = filters[index];
          final selected = item.value == _filter;
          return ChoiceChip(
            label: Text(item.label),
            selected: selected,
            selectedColor: AppColors.primary.withValues(alpha: 0.15),
            labelStyle: TextStyle(
              color: selected
                  ? AppColors.primary
                  : (isDark ? AppColors.slate300 : AppColors.slate600),
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => setState(() => _filter = item.value),
            backgroundColor: isDark ? AppColors.slate800 : AppColors.slate100,
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: filters.length,
      ),
    );
  }

  List<Technician> _filteredTechnicians(Set<String> favoriteIds) {
    final baseList = _filter == 'favorites'
        ? _buildFavoritesList(favoriteIds)
        : (_isSearching ? _searchResults : <Technician>[]);

    final filtered = baseList.where((tech) {
      if (_filter == 'favorites') {
        if (!favoriteIds.contains(tech.id)) return false;
        return true;
      } else if (_filter != 'all' && tech.status.value != _filter) {
        return false;
      }
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return tech.name.toLowerCase().contains(q) ||
          (tech.email?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final aFav = favoriteIds.contains(a.id);
      final bFav = favoriteIds.contains(b.id);
      if (aFav != bFav) return aFav ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return filtered;
  }

  List<Technician> _buildFavoritesList(Set<String> favoriteIds) {
    final byId = <String, Technician>{};
    for (final tech in _cachedFavorites) {
      if (favoriteIds.contains(tech.id)) byId[tech.id] = tech;
    }
    for (final tech in _technicians) {
      if (favoriteIds.contains(tech.id)) byId[tech.id] = tech;
    }
    for (final tech in _searchResults) {
      if (favoriteIds.contains(tech.id)) byId[tech.id] = tech;
    }
    return byId.values.toList();
  }

  void _applySearch() {
    final raw = _inputQuery.trim();
    if (raw.isEmpty) {
      setState(() {
        _query = '';
        _isSearching = false;
      });
      return;
    }
    if (raw.length < 3) {
      _showSnack('Digite pelo menos 3 letras para pesquisar');
      return;
    }
    setState(() {
      _query = raw;
      _isSearching = true;
    });
    _searchTechnicians(raw);
  }

  Future<void> _searchTechnicians(String query) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await FirestoreTechnicianService.search(query: query);
      if (!mounted) return;
      setState(() => _searchResults = results);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
      _showSnack('Erro ao pesquisar técnicos');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBody({
    required List<Technician> list,
    required bool isDark,
    required Color surface,
    required Color border,
    required Color text,
    required Color subtitle,
    required Set<String> favoriteIds,
  }) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(
          'Erro ao carregar técnicos',
          style: AppTypography.bodyText.copyWith(color: subtitle),
        ),
      );
    }
    if (list.isEmpty) {
      return Center(
        child: Text(
          'Nenhum técnico encontrado',
          style: AppTypography.bodyText.copyWith(color: subtitle),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isTabletPortrait = width >= 600 && width < 900;
        final isTabletLandscape = width >= 900;
        final crossAxisCount = isTabletLandscape ? 3 : (isTabletPortrait ? 2 : 1);

        Widget buildCard(Technician tech, int index) {
          final isExternal = !_technicians.any((t) => t.id == tech.id);
          final isSelected = widget.isSelectionMode && tech.id == widget.selectedTechnicianId;
          return AnimatedListItem(
            index: index,
            child: _TechnicianCard(
              tech: tech,
              surface: surface,
              border: isSelected ? AppColors.primary : border,
              text: text,
              subtitle: subtitle,
              isDark: isDark,
              isFavorite: favoriteIds.contains(tech.id),
              isExternal: isExternal,
              isSelected: isSelected,
              isSelectionMode: widget.isSelectionMode,
              onFavorite: () => _toggleFavorite(tech, favoriteIds),
              onCall: () => _showSnack('Em breve: chamada'),
              onProfile: () => _openProfile(tech),
              onAssign: () {
                if (widget.isSelectionMode) {
                  Navigator.pop(context, tech.id);
                } else {
                  _showSnack('Técnico selecionado: ${tech.name}');
                }
              },
              onSelect: widget.isSelectionMode
                  ? () => Navigator.pop(context, tech.id)
                  : null,
            ),
          );
        }

        if (crossAxisCount > 1) {
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 225,
            ),
            itemCount: list.length,
            itemBuilder: (_, index) => buildCard(list[index], index),
          );
        }

        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, index) => buildCard(list[index], index),
        );
      },
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openProfile(Technician tech) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TechnicianProfileScreen(
          technician: tech,
          onCall: () => _showSnack('Em breve: chamada'),
          onAssign: () => _showSnack('Em breve: atribuir ordem'),
        ),
      ),
    );
  }

  Future<void> _loadTechnicians() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final currentUserId = Provider.of<UserProvider>(
        context,
        listen: false,
      ).id;
      final results = await Future.wait([
        FirestoreTechnicianService.getAll(),
        FirestoreTechnicianService.getFavorites(),
        FirestoreTechnicianService.getFavoriteDetails(),
      ]);
      final list = (results[0] as List<Technician>)
          .where((tech) => tech.id != currentUserId)
          .toList();
      final favoriteDetails = results[2] as List<Technician>;
      setState(() {
        _technicians = list;
        if (favoriteDetails.isNotEmpty) {
          _cachedFavorites = favoriteDetails;
        }
      });
      if (favoriteDetails.isNotEmpty) {
        await FirestoreTechnicianService.saveCachedFavorites(favoriteDetails);
      }
      await _refreshCachedFavorites(
        context.read<UserProvider>().favoriteTechnicianUids.toSet(),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite(Technician tech, Set<String> favoriteIds) async {
    final isFavorite = favoriteIds.contains(tech.id);

    // Optimistic UI update already handled by provider or local set
    await context.read<UserProvider>().toggleFavoriteTechnician(tech.id);

    await _updateCachedFavorites(tech: tech, isFavorite: !isFavorite);
    await _refreshCachedFavorites(
      context.read<UserProvider>().favoriteTechnicianUids.toSet(),
    );
  }

  Future<void> _loadCachedFavorites() async {
    final cached = await FirestoreTechnicianService.loadCachedFavorites();
    if (!mounted) return;
    setState(() {
      _cachedFavorites = cached;
    });
  }

  Future<void> _updateCachedFavorites({
    required Technician tech,
    required bool isFavorite,
  }) async {
    final updated = List<Technician>.from(_cachedFavorites);
    if (isFavorite) {
      final exists = updated.any((t) => t.id == tech.id);
      if (!exists) updated.add(tech);
    } else {
      updated.removeWhere((t) => t.id == tech.id);
    }
    if (!mounted) return;
    setState(() => _cachedFavorites = updated);
    await FirestoreTechnicianService.saveCachedFavorites(updated);
  }

  Future<void> _refreshCachedFavorites(Set<String> favoriteIds) async {
    if (favoriteIds.isEmpty) return;
    final updated = _buildFavoritesList(favoriteIds);
    if (!mounted) return;
    setState(() => _cachedFavorites = updated);
    await FirestoreTechnicianService.saveCachedFavorites(updated);
  }
}

class _TechnicianCard extends StatelessWidget {
  final Technician tech;
  final Color surface;
  final Color border;
  final Color text;
  final Color subtitle;
  final bool isDark;
  final bool isFavorite;
  final bool isExternal;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback? onFavorite;
  final VoidCallback? onCall;
  final VoidCallback? onProfile;
  final VoidCallback? onAssign;
  final VoidCallback? onSelect;

  const _TechnicianCard({
    required this.tech,
    required this.surface,
    required this.border,
    required this.text,
    required this.subtitle,
    required this.isDark,
    required this.isFavorite,
    required this.isExternal,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.onFavorite,
    this.onCall,
    this.onProfile,
    this.onAssign,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = tech.status.color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isSelectionMode ? onSelect : onProfile,
        child: GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 16,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: statusColor.withValues(alpha: 0.15),
                      backgroundImage: tech.avatarUrl != null
                          ? NetworkImage(tech.avatarUrl!)
                          : null,
                      child: tech.avatarUrl == null
                          ? Text(
                              tech.name.isNotEmpty ? tech.name[0] : '?',
                              style: AppTypography.subtitle2.copyWith(
                                color: statusColor,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tech.name,
                          style: AppTypography.bodyText.copyWith(
                            color: text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tech.role,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        if (tech.email != null && tech.email!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            tech.email!,
                            style: AppTypography.captionSmall.copyWith(
                              color: subtitle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _StatusBadge(status: tech.status),
                      if (isExternal) ...[
                        const SizedBox(height: 6),
                        _TagBadge(label: 'Plataforma', isDark: isDark),
                      ],
                      const SizedBox(height: 8),
                      IconButton(
                        onPressed: onFavorite,
                        icon: Icon(
                          isFavorite ? Icons.star : Icons.star_border,
                          size: 18,
                          color: isFavorite ? AppColors.primary : null,
                        ),
                        tooltip: isFavorite
                            ? 'Remover favorito'
                            : 'Adicionar favorito',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (tech.rating > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF141414) : AppColors.slate100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            tech.rating.toStringAsFixed(1),
                            style: AppTypography.captionSmall.copyWith(
                              color: subtitle,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (tech.reviewCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF141414) : AppColors.slate100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${tech.reviewCount} avaliações',
                        style: AppTypography.captionSmall.copyWith(
                          color: subtitle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141414) : AppColors.slate100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${tech.completed} tarefas',
                      style: AppTypography.captionSmall.copyWith(
                        color: subtitle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isSelectionMode) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSelected ? AppColors.success : AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: onSelect,
                      icon: Icon(
                        isSelected ? Icons.check_circle : Icons.person_add_alt_1,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: Text(
                        isSelected ? 'Selecionado' : 'Selecionar',
                        style: AppTypography.captionSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ] else ...[
                    IconButton(
                      onPressed: onProfile,
                      icon: const Icon(Icons.person_outline, size: 18, color: AppColors.primary),
                      tooltip: 'Perfil',
                    ),
                    IconButton(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_outlined, size: 18, color: AppColors.primary),
                      tooltip: 'Ligar',
                    ),
                    IconButton(
                      onPressed: onAssign,
                      icon: const Icon(
                        Icons.assignment_turned_in_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      tooltip: 'Atribuir',
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final TechnicianStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    widget_status.StatusType st;
    switch (status) {
      case TechnicianStatus.available:
        st = widget_status.StatusType.completed;
        break;
      case TechnicianStatus.busy:
        st = widget_status.StatusType.pending;
        break;
      case TechnicianStatus.offline:
        st = widget_status.StatusType.cancelled;
        break;
    }
    return widget_status.StatusBadge(
      status: st,
      label: status.label,
      fontSize: 11,
    );
  }
}

class _TagBadge extends StatelessWidget {
  final String label;
  final bool isDark;

  const _TagBadge({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final background = isDark ? AppColors.slate800 : AppColors.slate100;
    final text = isDark ? AppColors.slate200 : AppColors.slate700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: text,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FilterItem {
  final String label;
  final String value;

  const _FilterItem({required this.label, required this.value});
}
