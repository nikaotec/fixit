import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../l10n/app_localizations.dart';
import '../widgets/ai_suggestion_modal.dart';
import '../models/order.dart';
import '../services/firestore_order_service.dart';
import '../services/firestore_technician_service.dart';
import '../providers/user_provider.dart';
import '../models/technician.dart';
import '../services/ai_service_helper.dart';
import '../services/mqtt_location_service.dart';
import '../services/tracking_link_service.dart';
import '../services/saas_manager.dart';
import '../core/di/injection.dart';
import 'execution_flow_screen.dart';
import '../services/global_voice_service.dart';

class OrderDetailsScreen extends StatefulWidget {
  final Order order;

  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  LatLng? _coords;
  bool _isGeocoding = false;
  String? _geoError;
  late Order _order;
  StreamSubscription? _ordersSub;
  StreamSubscription<VoiceIntent>? _voiceSub;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _coords = _orderCoords(_order);
    if (_coords == null) {
      _loadCachedCoords().then((cached) {
        if (cached != null) {
          setState(() => _coords = cached);
        } else {
          _fetchGeocodedCoords();
        }
      });
    }

    _subscribeToVoiceCommands();
  }

  void _subscribeToVoiceCommands() {
    _voiceSub = GlobalVoiceService().intentStream.listen((intent) {
      if (!mounted) return;
      if (intent is StartActionIntent && intent.actionType == 'maintenance') {
        _showStartMaintenanceOptions();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connectRealtime();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    _voiceSub?.cancel();
    super.dispose();
  }

  void _connectRealtime() {
    _ordersSub?.cancel();
    _ordersSub = FirestoreOrderService.streamById(_order.id).listen((updated) {
      if (updated != null && mounted) {
        setState(() {
          _order = updated;
          _coords = _orderCoords(_order) ?? _coords;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final currentUserId = Provider.of<UserProvider>(context).id;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(title: Text(l10n.orderDetailsTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(isDark, currentUserId, l10n),
            const SizedBox(height: 16),
            _buildMapCard(isDark, l10n),
            const SizedBox(height: 16),
            _buildChecklistCard(isDark, l10n),
            const SizedBox(height: 16),
            _buildTechnicianCard(isDark, currentUserId, l10n),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _showStartMaintenanceOptions,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_arrow, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    l10n.startMaintenance,
                    style: AppTypography.button.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    bool isDark,
    String? currentUserId,
    AppLocalizations l10n,
  ) {
    final roleLabel = _roleLabelForOrder(_order, currentUserId, l10n);
    final typeLabel = _orderTypeLabel(l10n);
    final cardBg = isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final cardBorder = isDark ? AppColors.borderLightDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.build, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _order.equipamento.nome,
                      style: AppTypography.headline3.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_order.equipamento.codigo.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.equipmentCodeValue(_order.equipamento.codigo),
                        style: AppTypography.caption.copyWith(
                          color: isDark
                              ? AppColors.slate300
                              : AppColors.slate600,
                        ),
                      ),
                    ],
                    if (_order.equipamento.qrCode.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.qrCodeValue(_order.equipamento.qrCode),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: isDark
                              ? AppColors.slate300
                              : AppColors.slate600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _badge(_statusLabel(_order.status, l10n), isDark),
              _chip(_order.priority, isDark),
              _chip(typeLabel, isDark),
              _chip(l10n.orderNumberLabel(_order.id), isDark),
              if (roleLabel != null) _roleChip(roleLabel, isDark),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _buildLocation(_order, l10n.locationNotSpecified),
            style: AppTypography.caption.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }

  String _orderTypeLabel(AppLocalizations l10n) {
    switch (_order.orderType) {
      case 'MANUTENCAO':
        return l10n.orderTypeMaintenance;
      case 'CONSERTO':
        return l10n.orderTypeRepair;
      case 'OUTROS':
        return l10n.orderTypeOther;
      default:
        return l10n.orderTypeMaintenance;
    }
  }

  Widget _buildMapCard(bool isDark, AppLocalizations l10n) {
    final LatLng? coords = _coords;
    final cardBg = isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final cardBorder = isDark ? AppColors.borderLightDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.clientAndLocation,
            style: AppTypography.subtitle1.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate800 : AppColors.slate100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.slate700 : AppColors.slate200,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: coords == null
                ? _buildMapPlaceholder(isDark)
                : FlutterMap(
                    options: MapOptions(initialCenter: coords, initialZoom: 15),
                    children: [
                      TileLayer(
                        urlTemplate: isDark
                            ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png'
                            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.fixit',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: coords,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            _buildLocation(_order, l10n.locationNotSpecified),
            style: AppTypography.caption.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistCard(bool isDark, AppLocalizations l10n) {
    final isMaintenance = _order.orderType == 'MANUTENCAO';
    final cardBg = isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final cardBorder = isDark ? AppColors.borderLightDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMaintenance
                ? l10n.assignedChecklist
                : l10n.problemDescriptionLabel,
            style: AppTypography.subtitle1.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isMaintenance
                ? (_order.checklist.nome.isNotEmpty
                      ? _order.checklist.nome
                      : l10n.checklistNotAssigned)
                : (_order.problemDescription?.isNotEmpty == true
                      ? _order.problemDescription!
                      : l10n.problemDescriptionEmpty),
            style: AppTypography.bodyText.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
          if (!isMaintenance &&
              (_order.equipmentBrand?.isNotEmpty == true ||
                  _order.equipmentModel?.isNotEmpty == true)) ...[
            const SizedBox(height: 8),
            Text(
              '${l10n.brandLabel}: ${_order.equipmentBrand ?? '-'}',
              style: AppTypography.caption.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.modelLabel}: ${_order.equipmentModel ?? '-'}',
              style: AppTypography.caption.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTechnicianCard(
    bool isDark,
    String? currentUserId,
    AppLocalizations l10n,
  ) {
    final roleLabel = _roleLabelForOrder(_order, currentUserId, l10n);
    final cardBg = isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final cardBorder = isDark ? AppColors.borderLightDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.assignedTechnician,
                      style: AppTypography.caption.copyWith(
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _order.responsavel?.name ?? l10n.unassigned,
                      style: AppTypography.bodyText.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_order.criador != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        l10n.createdBy(_order.criador!.name),
                        style: AppTypography.captionSmall.copyWith(
                          color: isDark ? AppColors.slate300 : AppColors.slate600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (roleLabel != null) ...[
                      const SizedBox(height: 6),
                      _roleChip(roleLabel, isDark),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: _showReassignModal,
              child: Text(l10n.reassign),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showReassignModal() async {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final technicians = await FirestoreTechnicianService.getFavoriteDetails();
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Optional: hide the currently assigned technician
      final availableTechs = technicians
          .where((t) => t.id != _order.responsavel?.id)
          .toList();

      showModalBottomSheet(
        context: context,
        backgroundColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.reassign,
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                if (availableTechs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Nenhum outro técnico disponível.',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.slate300
                            : AppColors.textPrimary,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: availableTechs.length,
                      separatorBuilder: (_, _) => Divider(
                        color: isDark ? AppColors.slate700 : AppColors.slate200,
                      ),
                      itemBuilder: (context, index) {
                        final tech = availableTechs[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isDark
                                ? AppColors.slate700
                                : AppColors.slate100,
                            backgroundImage: tech.avatarUrl != null
                                ? NetworkImage(tech.avatarUrl!)
                                : null,
                            child: tech.avatarUrl == null
                                ? Text(
                                    tech.name.isNotEmpty
                                        ? tech.name[0].toUpperCase()
                                        : '?',
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  )
                                : null,
                          ),
                          title: Text(
                            tech.name,
                            style: AppTypography.bodyText.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          subtitle: tech.role.isNotEmpty
                              ? Text(
                                  tech.role,
                                  style: AppTypography.captionSmall.copyWith(
                                    color: isDark
                                        ? AppColors.slate400
                                        : AppColors.slate500,
                                  ),
                                )
                              : null,
                          onTap: () async {
                            Navigator.pop(context); // close modal
                            _reassignOrder(tech);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.errorLoadingTechnicians(e.toString()))));
    }
  }

  Future<void> _reassignOrder(Technician tech) async {
    final currentUserId = Provider.of<UserProvider>(context, listen: false).id;
    if (currentUserId == null) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      await FirestoreOrderService.reassignOrder(
        orderId: _order.id,
        targetTechnicianId: tech.id,
        targetTechnicianName: tech.name,
        reassignedById: currentUserId,
      );
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.osForwardedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorForwardingOs(e.toString())),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Widget _chip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: isDark ? AppColors.borderLightDark : AppColors.borderLight),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: isDark ? AppColors.slate200 : AppColors.slate600,
          fontWeight: FontWeight.w600,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _badge(String status, bool isDark) {
    Color bg;
    Color text;
    Color border;
    IconData icon;
    final normalized = status.toLowerCase();
    if (normalized.contains('atras') || normalized.contains('cancel')) {
      bg = isDark ? AppColors.statusFailedBgDark : AppColors.statusFailedBg;
      text = isDark
          ? AppColors.statusFailedTextDark
          : AppColors.statusFailedText;
      border = text;
      icon = Icons.warning_amber_rounded;
    } else if (normalized.contains('andamento')) {
      bg = isDark
          ? AppColors.statusInProgressBgDark
          : AppColors.statusInProgressBg;
      text = isDark
          ? AppColors.statusInProgressTextDark
          : AppColors.statusInProgressText;
      border = text;
      icon = Icons.settings;
    } else if (normalized.contains('conclu') ||
        normalized.contains('finaliz')) {
      bg = isDark
          ? AppColors.statusCompletedBgDark
          : AppColors.statusCompletedBg;
      text = isDark
          ? AppColors.statusCompletedTextDark
          : AppColors.statusCompletedText;
      border = text;
      icon = Icons.check_circle_outline;
    } else {
      bg = isDark ? AppColors.statusPendingBgDark : AppColors.statusPendingBg;
      text = isDark
          ? AppColors.statusPendingTextDark
          : AppColors.statusPendingText;
      border = text;
      icon = Icons.schedule;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: text),
          const SizedBox(width: 4),
          Text(
            status,
            style: AppTypography.captionSmall.copyWith(
              color: text,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _buildLocation(Order order, String locationNotSpecified) {
    final equipmentLocation = order.equipamento.localizacao;
    if (equipmentLocation != null && equipmentLocation.isNotEmpty) {
      return equipmentLocation;
    }
    final client = order.cliente;
    if (client == null) return locationNotSpecified;
    final parts = [
      if (client.rua != null) client.rua,
      if (client.numero != null) client.numero,
      if (client.bairro != null) client.bairro,
      if (client.cidade != null) client.cidade,
    ].where((e) => e != null && e.isNotEmpty).map((e) => e!).toList();
    if (parts.isEmpty) return locationNotSpecified;
    return parts.join(' • ');
  }

  String? _roleLabelForOrder(
    Order order,
    String? currentUserId,
    AppLocalizations l10n,
  ) {
    if (currentUserId == null) return null;
    final isCreator = order.criador?.id == currentUserId;
    final isResponsible = order.responsavel?.id == currentUserId;
    if (isCreator && isResponsible) return l10n.roleCreatorResponsible;
    if (isCreator) return l10n.roleCreator;
    if (isResponsible) return l10n.roleResponsible;
    return null;
  }

  Widget _roleChip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: isDark ? AppColors.slate200 : AppColors.slate700,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> _showStartMaintenanceOptions() async {
    if (!mounted) return;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final currentSub = userProvider.companySubscription;

    // AI Summary — opcional, não bloqueia navegação, exige plano Pro/Business
    if (SaaSManager.hasFeatureAccess(currentSub, 'ai_summaries')) {
      try {
        final aiHelper = getIt<AIServiceHelper>();
        final summary = await aiHelper.getSummaryForOrder(_order.id);

        if (summary != null && mounted) {
          await showAISuggestionModal(
            context,
            summary,
            onAccept: () => aiHelper.acceptSummary(_order.id),
            onReject: () => aiHelper.rejectSummary(_order.id),
            onEdit: (edited) => aiHelper.editSummary(_order.id, edited),
          );
        }
      } catch (e) {
        debugPrint('AI summary falhou (opcional): $e');
      }
    } else {
      print('ℹ️ AI Summary ignorado: Recurso premium não disponível no plano atual.');
    }

    if (!mounted) return;

    // Tracking link — opcional, exige plano Business
    if (SaaSManager.hasFeatureAccess(currentSub, 'tracking_links')) {
      try {
        final trackingService = getIt<TrackingLinkService>();
        await trackingService.generateTrackingLink(_order.id);
      } catch (e) {
        debugPrint('Tracking link falhou (opcional): $e');
      }

      // MQTT location — opcional, exige plano Business
      try {
        final mqttService = getIt<MQTTLocationService>();
        await mqttService.startTracking(_order.id);
      } catch (e) {
        debugPrint('MQTT tracking falhou (opcional): $e');
      }
    } else {
      print('ℹ️ Tracking Link & MQTT ignorados: Recurso premium não disponível no plano atual.');
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExecutionFlowScreen(
          orderId: _order.id,
          qrPayload: _order.equipamento.qrCode.isNotEmpty
              ? _order.equipamento.qrCode
              : null,
          equipmentTitle: _order.equipamento.nome,
          orderType: _order.orderType,
        ),
      ),
    );
  }

  Widget _buildMapPlaceholder(bool isDark) {
    final textColor = isDark ? AppColors.slate300 : AppColors.slate600;
    if (_isGeocoding) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)!.searchingLocation,
            style: AppTypography.caption.copyWith(color: textColor),
          ),
        ],
      );
    }
    if (_geoError != null) {
      return Center(
        child: Text(
          _geoError!,
          style: AppTypography.caption.copyWith(color: textColor),
          textAlign: TextAlign.center,
        ),
      );
    }
    return const Center(
      child: Icon(Icons.map, color: AppColors.primary, size: 48),
    );
  }

  Future<void> _fetchGeocodedCoords() async {
    final query = _buildAddressQuery(_order);
    if (query == null) {
      setState(
        () => _geoError = AppLocalizations.of(context)!.locationUnavailable,
      );
      return;
    }
    setState(() {
      _isGeocoding = true;
      _geoError = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '1',
      });
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'fixit-app', 'Accept-Language': 'pt-BR'},
      );
      if (response.statusCode != 200) {
        setState(() {
          _geoError = AppLocalizations.of(context)!.locationUnavailable;
          _isGeocoding = false;
        });
        return;
      }
      final data = jsonDecode(response.body);
      if (data is List && data.isNotEmpty) {
        final item = data.first;
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lon = double.tryParse(item['lon']?.toString() ?? '');
        if (lat != null && lon != null) {
          await _saveCachedCoords(query, lat, lon);
          setState(() {
            _coords = LatLng(lat, lon);
            _isGeocoding = false;
          });
          return;
        }
      }
      setState(() {
        _geoError = AppLocalizations.of(context)!.locationUnavailable;
        _isGeocoding = false;
      });
    } catch (_) {
      setState(() {
        _geoError = AppLocalizations.of(context)!.locationFetchError;
        _isGeocoding = false;
      });
    }
  }

  String? _buildAddressQuery(Order order) {
    final client = order.cliente;
    if (client == null) return null;
    final parts = [
      if (client.rua != null) client.rua,
      if (client.numero != null) client.numero,
      if (client.bairro != null) client.bairro,
      if (client.cidade != null) client.cidade,
      if (client.estado != null) client.estado,
    ].where((e) => e != null && e.isNotEmpty).map((e) => e!).toList();
    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  Future<LatLng?> _loadCachedCoords() async {
    final query = _buildAddressQuery(_order);
    if (query == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_cacheKeyForAddress(query));
    if (value == null) return null;
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  Future<void> _saveCachedCoords(String query, double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKeyForAddress(query), '$lat,$lng');
  }

  String _cacheKeyForAddress(String query) {
    return 'geo_cache_${query.toLowerCase()}';
  }

  LatLng? _orderCoords(Order order) {
    final lat = order.equipamento.latitude;
    final lng = order.equipamento.longitude;
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  String _statusLabel(String raw, AppLocalizations l10n) {
    switch (raw) {
      case 'EM_ANDAMENTO':
        return l10n.statusInProgress;
      case 'FINALIZADA':
        return l10n.statusFinished;
      case 'ATRASADA':
        return l10n.statusOverdue;
      case 'CANCELADA':
        return l10n.statusCancelled;
      default:
        return l10n.statusPending;
    }
  }
}
