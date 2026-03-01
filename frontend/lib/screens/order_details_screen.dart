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
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../models/order.dart';
import '../services/firestore_order_service.dart';
import '../services/firestore_technician_service.dart';
import '../providers/user_provider.dart';
import '../models/technician.dart';
import 'maintenance_execution_entry_screen.dart';
import 'execution_flow_screen.dart';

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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connectRealtime();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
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
    final surface = isDark ? AppColors.surfaceDarkTheme : Colors.white;
    final border = isDark ? AppColors.borderDefaultDark : AppColors.borderLight;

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
            NeumorphicButton(
              onPressed: _showStartMaintenanceOptions,
              color: AppColors.success,
              isPrimary: true,
              borderRadius: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_arrow, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    l10n.startMaintenance,
                    style: AppTypography.button.copyWith(color: Colors.white),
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
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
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
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 16,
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
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 16,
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
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 16,
      child: Row(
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
          OutlinedButton(
            onPressed: _showReassignModal,
            child: Text(l10n.reassign),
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
                      separatorBuilder: (_, __) => Divider(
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
      ).showSnackBar(SnackBar(content: Text('Erro ao carregar técnicos: $e')));
    }
  }

  Future<void> _reassignOrder(Technician tech) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      await FirestoreOrderService.assignTechnician(
        orderId: _order.id,
        technicianId: tech.id,
        technicianName: tech.name,
      );
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('OS reatribuída com sucesso!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao reatribuir: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Widget _chip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: isDark ? AppColors.slate200 : AppColors.slate600,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _badge(String status, bool isDark) {
    Color bg;
    Color text;
    Color? border;
    IconData icon;
    final normalized = status.toLowerCase();
    if (normalized.contains('atras') || normalized.contains('cancel')) {
      bg = isDark ? AppColors.statusFailedBgDark : AppColors.statusFailedBg;
      text = isDark
          ? AppColors.statusFailedTextDark
          : AppColors.statusFailedText;
      border = isDark ? AppColors.statusFailedBorderDark : null;
      icon = Icons.warning_amber_rounded;
    } else if (normalized.contains('andamento')) {
      bg = isDark
          ? AppColors.statusInProgressBgDark
          : AppColors.statusInProgressBg;
      text = isDark
          ? AppColors.statusInProgressTextDark
          : AppColors.statusInProgressText;
      border = isDark ? AppColors.statusInProgressBorderDark : null;
      icon = Icons.settings;
    } else if (normalized.contains('conclu') ||
        normalized.contains('finaliz')) {
      bg = isDark
          ? AppColors.statusCompletedBgDark
          : AppColors.statusCompletedBg;
      text = isDark
          ? AppColors.statusCompletedTextDark
          : AppColors.statusCompletedText;
      border = isDark ? AppColors.statusCompletedBorderDark : null;
      icon = Icons.check_circle_outline;
    } else {
      bg = isDark ? AppColors.statusPendingBgDark : AppColors.statusPendingBg;
      text = isDark
          ? AppColors.statusPendingTextDark
          : AppColors.statusPendingText;
      border = AppColors.statusPendingBorder;
      icon = Icons.schedule;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: border != null ? Border.all(color: border, width: 1.5) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: text),
          const SizedBox(width: 4),
          Text(
            status,
            style: AppTypography.captionSmall.copyWith(
              color: text,
              fontWeight: FontWeight.w600,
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
    if (_order.orderType != 'MANUTENCAO') {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ExecutionFlowScreen(
            orderId: _order.id,
            orderType: _order.orderType,
          ),
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? Colors.white : AppColors.textPrimary;
    final subtitle = isDark ? AppColors.slate300 : AppColors.slate600;
    final surface = isDark ? AppColors.surfaceDarkTheme : Colors.white;
    final l10n = AppLocalizations.of(context)!;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate700 : AppColors.slate200,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.maintenanceExecutionStartTitle,
                style: AppTypography.subtitle1.copyWith(
                  color: text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.chooseEquipmentIdentification,
                style: AppTypography.bodyTextSmall.copyWith(color: subtitle),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MaintenanceExecutionEntryScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(l10n.scanQrCodeButton),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await _showManualCodeDialog();
                },
                icon: const Icon(Icons.keyboard),
                label: Text(l10n.typeCodeButton),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showManualCodeDialog() async {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    final code = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.equipmentCodeLabel),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(hintText: l10n.equipmentCodeHint),
            textInputAction: TextInputAction.done,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();
                Navigator.pop(context, value.isEmpty ? null : value);
              },
              child: Text(l10n.continueButton),
            ),
          ],
        );
      },
    );

    if (code == null || code.isEmpty || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MaintenanceExecutionEntryScreen(initialEquipmentCode: code),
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
