import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fixit/l10n/app_localizations.dart';
import 'package:fixit/theme/app_colors.dart';
import 'package:fixit/theme/app_typography.dart';
import 'package:fixit/widgets/neumorphic_container.dart';
import 'package:fixit/widgets/voice_suffix_icon.dart';
import 'package:fixit/providers/user_provider.dart';
import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/usecases/technician/search_technicians_usecase.dart';
import 'package:fixit/domain/usecases/technician/get_favorites_technicians_usecase.dart';
import 'package:fixit/core/di/injection.dart';

class TechnicianSearchScreen extends StatefulWidget {
  final Set<String>? initialFavoriteIds;
  final String? onSelectTechnician;

  const TechnicianSearchScreen({
    super.key,
    this.initialFavoriteIds,
    this.onSelectTechnician,
  });

  @override
  State<TechnicianSearchScreen> createState() => _TechnicianSearchScreenState();
}

class _TechnicianSearchScreenState extends State<TechnicianSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  
  List<TechnicianEntity> _searchResults = [];
  List<TechnicianEntity> _favorites = [];
  bool _isLoading = false;
  String _selectedTechnicianId = '';
  UserProvider? _userProvider;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _userProvider = Provider.of<UserProvider>(context, listen: false);
      _userProvider?.addListener(_onFavoritesChanged);
      _loadFavorites();
    });
  }

  @override
  void dispose() {
    _userProvider?.removeListener(_onFavoritesChanged);
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      _loadFavorites();
    }
  }

  void _onSearchChanged() {
    if (_searchController.text.isNotEmpty) {
      _performSearch(_searchController.text);
    } else {
      _searchResults = [];
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;
    
    setState(() => _isLoading = true);
    
    try {
      final useCase = getIt<SearchTechniciansUseCase>();
      final result = await useCase(SearchTechniciansParams(query: query));
      
      result.fold(
        (failure) {
          if (mounted) {
            setState(() => _isLoading = false);
            _showError(failure.message);
          }
        },
        (technicians) {
          if (mounted) {
            setState(() {
              _searchResults = technicians;
              _isLoading = false;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Erro ao pesquisar técnicos');
      }
    }
  }

  Future<void> _loadFavorites() async {
    if (_userProvider == null) return;
    
    final favoriteUids = _userProvider!.favoriteTechnicianUids;
    
    if (favoriteUids.isEmpty) {
      setState(() => _favorites = []);
      return;
    }
    
    try {
      final useCase = getIt<GetFavoritesTechniciansUseCase>();
      final result = await useCase(GetFavoritesTechniciansParams(favoriteUids: favoriteUids));
      
      result.fold(
        (failure) {
          if (mounted) {
            _showError(failure.message);
          }
        },
        (technicians) {
          if (mounted) {
            setState(() => _favorites = technicians);
          }
        },
      );
    } catch (e) {
      if (mounted) {
        _showError('Erro ao carregar técnicos favoritos');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }

  void _toggleFavorite(String technicianId) {
    _userProvider?.toggleFavoriteTechnician(technicianId);
  }

  void _selectTechnician(TechnicianEntity technician) {
    if (widget.onSelectTechnician != null) {
      Navigator.pop(context, technician.id.value);
    } else {
      _selectedTechnicianId = technician.id.value;
    }
  }

  List<Widget> _buildSearchResults() {
    if (_searchController.text.isEmpty) return [];
    
    if (_isLoading) {
      return [
        const SizedBox(height: 100),
        Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ];
    }
    
    if (_searchResults.isEmpty) {
      return [
        const SizedBox(height: 100),
        Center(
          child: Text(
            AppLocalizations.of(context)?.noTechniciansFound ?? 'Nenhum técnico encontrado',
            style: AppTypography.bodyText.copyWith(color: AppColors.slate400),
          ),
        ),
      ];
    }
    
    return _searchResults.map((tech) => _buildTechnicianItem(tech)).toList();
  }

  Widget _buildTechnicianItem(TechnicianEntity technician) {
    final isSelected = _selectedTechnicianId == technician.id.value;
    final isFavorite = _favorites.any((f) => f.id.value == technician.id.value);

    return NeumorphicContainer(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : null,
      borderRadius: 12,
      isDebossed: true,
      child: InkWell(
        onTap: () => _selectTechnician(technician),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              backgroundImage: technician.photoUrl != null && technician.photoUrl!.isNotEmpty
                  ? NetworkImage(technician.photoUrl!)
                  : null,
              child: technician.photoUrl == null || technician.photoUrl!.isEmpty
                  ? Text(
                      technician.name.substring(0, 1).toUpperCase(),
                      style: AppTypography.bodyTextBold.copyWith(color: AppColors.primary),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    technician.name,
                    style: AppTypography.bodyTextBold,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    technician.email,
                    style: AppTypography.bodyText.copyWith(color: AppColors.slate400),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                isFavorite ? Icons.star : Icons.star_border,
                color: isFavorite ? AppColors.primary : AppColors.slate400,
              ),
              onPressed: () => _toggleFavorite(technician.id.value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesSection() {
    if (_favorites.isEmpty) return const SizedBox.shrink();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            AppLocalizations.of(context)?.favorites ?? 'Favorites',
            style: AppTypography.bodyTextBold.copyWith(color: AppColors.primary),
          ),
        ),
        ..._favorites.map((tech) => _buildTechnicianItem(tech)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.slate900 : AppColors.slate50,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.slate800 : Colors.white,
        elevation: 0,
        title: NeumorphicContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          borderRadius: 8,
          isDebossed: true,
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            decoration: InputDecoration(
              hintText: l10n.searchTechnicians,
              border: InputBorder.none,
              prefixIcon: const Icon(Icons.search, color: AppColors.slate400),
              suffixIcon: VoiceSuffixIcon(controller: _searchController),
            ),
            style: AppTypography.bodyText,
            onChanged: (value) => _onSearchChanged(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_favorites.isNotEmpty) ...[
            _buildFavoritesSection(),
            const Divider(height: 1),
          ],
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: _buildSearchResults(),
            ),
          ),
        ],
      ),
    );
  }
}
