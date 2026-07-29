import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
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
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/animated_list_item.dart';
import '../presentation/widgets/status_badge.dart' as badge;
import '../presentation/widgets/action_button.dart';
import 'create_service_order_screen.dart';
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
import '../services/firestore_checklist_service.dart';
import 'package:intl/intl.dart';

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
    _ordersSub = FirestoreOrderService.streamById(
      _order.id,
      sourceCompanyId: _order.sourceCompanyId,
    ).listen((updated) {
      if (updated != null && mounted) {
        setState(() {
          _order = updated;
          _coords = _orderCoords(_order) ?? _coords;
        });
      }
    });
  }

  bool _isPendingAcceptance(String? currentUserId) {
    if (currentUserId == null || _order.responsavel?.id != currentUserId) {
      return false;
    }
    final status = _order.status.toUpperCase();
    final acc = _order.acceptanceStatus?.toUpperCase();
    return acc == 'PENDENTE' || status == 'PENDENTE_ACEITACAO';
  }

  bool _isOrderEditable(Order order) {
    final s = order.status.toUpperCase();
    return s == 'ABERTA' || s == 'PENDENTE_ACEITACAO' || s == 'PENDENTE' || s == 'OPEN' || s == 'PENDING';
  }

  bool _isOrderCanStart(Order order, String? currentUserId) {
    if (_isPendingAcceptance(currentUserId)) return false;
    final s = order.status.toUpperCase();
    return s == 'ABERTA' || s == 'PENDENTE' || s == 'PENDENTE_ACEITACAO' || s == 'ATRIBUIDA' || s == 'OPEN' || s == 'PENDING';
  }

  bool _isOrderInProgress(Order order) {
    final s = order.status.toUpperCase();
    return s == 'EM_ANDAMENTO' || s == 'EM_EXECUCAO' || s.contains('PROGRESS') || s.contains('EXECU');
  }

  bool _hasExecutionDetails(Order order) {
    final s = order.status.toUpperCase();
    return s == 'CONCLUIDA' || s == 'FINALIZADA' || s.contains('COMPLET') || s.contains('FINISH') || s.contains('CONCLU') || s.contains('FINALIZ');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final currentUserId = Provider.of<UserProvider>(context).id;
    final editable = _isOrderEditable(_order);
    final isPendingAcc = _isPendingAcceptance(currentUserId);
    final canStart = _isOrderCanStart(_order, currentUserId);
    final inProgress = _isOrderInProgress(_order);
    final showExecutionDetails = _hasExecutionDetails(_order);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(l10n.orderDetailsTitle, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedListItem(
              index: 0,
              child: _buildHeader(isDark, currentUserId, l10n, editable),
            ),
            const SizedBox(height: 16),
            AnimatedListItem(
              index: 1,
              child: _buildMapCard(isDark, l10n, editable),
            ),
            const SizedBox(height: 16),
            AnimatedListItem(
              index: 2,
              child: _buildChecklistCard(isDark, l10n, editable),
            ),
            const SizedBox(height: 16),
            AnimatedListItem(
              index: 3,
              child: _buildTechnicianCard(isDark, currentUserId, l10n, editable),
            ),
            if (showExecutionDetails) ...[
              const SizedBox(height: 16),
              AnimatedListItem(
                index: 4,
                child: _buildExecutionDetailsCard(isDark, l10n),
              ),
            ],
            if (isPendingAcc) ...[
              const SizedBox(height: 20),
              AnimatedListItem(
                index: 5,
                child: _buildAcceptanceCard(l10n, currentUserId),
              ),
            ],
            if (canStart) ...[
              const SizedBox(height: 20),
              AnimatedListItem(
                index: 5,
                child: ActionButton(
                  label: l10n.startMaintenance,
                  leadingIcon: Icons.play_arrow,
                  onPressed: _showStartMaintenanceOptions,
                  isExpanded: true,
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
            if (inProgress) ...[
              const SizedBox(height: 20),
              AnimatedListItem(
                index: 5,
                child: ActionButton(
                  label: 'Continuar Execução',
                  leadingIcon: Icons.play_arrow,
                  onPressed: _showStartMaintenanceOptions,
                  isExpanded: true,
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    bool isDark,
    String? currentUserId,
    AppLocalizations l10n,
    bool isEditable,
  ) {
    final roleLabel = _roleLabelForOrder(_order, currentUserId, l10n);
    final typeLabel = _orderTypeLabel(l10n);

    return GlassCard(
      padding: const EdgeInsets.all(16),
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
              if (isEditable)
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  onPressed: _showEditGeneralInfoModal,
                  tooltip: 'Editar Informações',
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              badge.StatusBadge(
                status: _mapStatus(_statusLabel(_order.status, l10n)),
                label: _statusLabel(_order.status, l10n),
              ),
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

  Widget _buildMapCard(bool isDark, AppLocalizations l10n, bool isEditable) {
    final LatLng? coords = _coords;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.clientAndLocation,
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
              if (isEditable)
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  onPressed: _showEditLocationModal,
                  tooltip: 'Editar Localização',
                ),
            ],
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

  Widget _buildChecklistCard(
    bool isDark,
    AppLocalizations l10n,
    bool isEditable,
  ) {
    final isMaintenance = _order.orderType == 'MANUTENCAO';

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isMaintenance ? Icons.checklist : Icons.report_problem,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMaintenance
                      ? l10n.assignedChecklist
                      : l10n.problemDescriptionLabel,
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
              if (isEditable && isMaintenance)
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  onPressed: _showEditChecklistModal,
                  tooltip: 'Editar Checklist',
                ),
            ],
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
    bool isEditable,
  ) {
    final roleLabel = _roleLabelForOrder(_order, currentUserId, l10n);

    return GlassCard(
      padding: const EdgeInsets.all(16),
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
                        color: isDark
                            ? AppColors.slate300
                            : AppColors.slate600,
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
                      Builder(builder: (context) {
                        final resolvedName = _order.criador!.name.trim().isNotEmpty
                            ? _order.criador!.name.trim()
                            : (_order.criador?.id == currentUserId
                                ? (FirebaseAuth.instance.currentUser?.displayName ??
                                    FirebaseAuth.instance.currentUser?.email?.split('@').first ??
                                    '')
                                : '');
                        return Text(
                          resolvedName.isNotEmpty
                              ? l10n.createdBy(resolvedName)
                              : 'Criador ID: ${_order.criador!.id}',
                          style: AppTypography.captionSmall.copyWith(
                            color: isDark
                                ? AppColors.slate300
                                : AppColors.slate600,
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      }),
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
          if (isEditable) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_note, size: 16),
                  onPressed: () async {
                    final updated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateServiceOrderScreen(orderToEdit: _order),
                      ),
                    );
                    if (updated == true && mounted) {
                      final freshDoc = await FirestoreOrderService.getById(id: _order.id);
                      if (mounted) {
                        setState(() => _order = freshDoc);
                      }
                    }
                  },
                  label: const Text('Editar OS'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  onPressed: _showReassignModal,
                  label: Text(l10n.reassign),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExecutionDetailsCard(bool isDark, AppLocalizations l10n) {
    final completedItems = _order.checklistInstanciado.where((i) => i.completed).length;
    final totalItems = _order.checklistInstanciado.length;
    final durationMinutes = _order.tempoExecucaoMinutos;
    final formattedDuration = durationMinutes != null
        ? '${(durationMinutes / 60).floor()}h ${durationMinutes % 60}min'
        : 'Não informada';

    final startDateStr = _order.dataInicioExecucao != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(_order.dataInicioExecucao!)
        : 'Não registrado';

    final endDateStr = _order.dataFinalizacao != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(_order.dataFinalizacao!)
        : 'Em andamento';

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment_turned_in, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dados da Execução & Conclusão',
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _detailRow('Técnico Responsável', _order.responsavel?.name ?? l10n.unassigned, isDark),
          const SizedBox(height: 8),
          _detailRow('Início da Manutenção', startDateStr, isDark),
          const SizedBox(height: 8),
          _detailRow('Finalização', endDateStr, isDark),
          const SizedBox(height: 8),
          _detailRow('Tempo de Execução', formattedDuration, isDark),
          if (totalItems > 0) ...[
            const SizedBox(height: 8),
            _detailRow('Itens do Checklist', '$completedItems de $totalItems concluídos', isDark),
          ],
          if (_order.recusalReason != null && _order.recusalReason!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Motivo da Recusa/Cancelamento:',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _order.recusalReason!,
                    style: AppTypography.bodyText.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_order.checklistInstanciado.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Detalhamento do Checklist Executado',
              style: AppTypography.subtitle2.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _order.checklistInstanciado.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _order.checklistInstanciado[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.slate800 : AppColors.slate100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: item.completed
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.slate300,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            item.completed
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: item.completed ? AppColors.success : AppColors.danger,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.descricao,
                                  style: AppTypography.bodyText.copyWith(
                                    color: isDark ? Colors.white : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (item.completedAt != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Concluído em ${DateFormat('dd/MM/yyyy HH:mm').format(item.completedAt!)}${item.completedBy != null ? ' por ${item.completedBy}' : ''}',
                                    style: AppTypography.captionSmall.copyWith(
                                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (item.observacao != null && item.observacao!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.slate900 : Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.notes, size: 16, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  item.observacao!,
                                  style: AppTypography.caption.copyWith(
                                    color: isDark ? AppColors.slate200 : AppColors.slate700,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if ((item.fotoUrl != null && item.fotoUrl!.isNotEmpty) ||
                          (item.videoUrl != null && item.videoUrl!.isNotEmpty)) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (item.fotoUrl != null && item.fotoUrl!.isNotEmpty)
                              _buildPhotoThumbnail(item.fotoUrl!, isDark),
                            if (item.videoUrl != null && item.videoUrl!.isNotEmpty)
                              _buildVideoBadge(item.videoUrl!, isDark),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAcceptanceCard(AppLocalizations l10n, String? currentUserId) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.warning,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Nova Atribuição • Aguardando Aceite',
                style: AppTypography.subtitle1.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Você foi atribuído como técnico responsável por esta Ordem de Serviço. Aceite a tarefa para confirmar o atendimento.',
            style: AppTypography.caption.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.stars, color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Text(
                '+50 XP no aceite  •  -30 XP na recusa',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _handleDeclineOrder(currentUserId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Recusar (-30 XP)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _handleAcceptOrder(currentUserId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Aceitar OS (+50 XP)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleAcceptOrder(String? techId) async {
    if (techId == null) return;
    try {
      await FirestoreOrderService.acceptOrder(
        orderId: _order.id,
        technicianId: techId,
        sourceCompanyId: _order.sourceCompanyId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ordem de Serviço aceita com sucesso! (+50 XP) 🎉'),
            backgroundColor: AppColors.success,
          ),
        );
        final freshDoc = await FirestoreOrderService.getById(
          id: _order.id,
          sourceCompanyId: _order.sourceCompanyId,
        );
        if (mounted) {
          setState(() => _order = freshDoc);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao aceitar OS: $e')),
        );
      }
    }
  }

  Future<void> _handleDeclineOrder(String? techId) async {
    if (techId == null) return;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text(
          'Recusar Ordem de Serviço',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A recusa deduzirá -30 XP do seu perfil técnico. Deseja informar o motivo da recusa?',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Motivo da recusa (opcional)',
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar Recusa'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await FirestoreOrderService.declineOrder(
          orderId: _order.id,
          technicianId: techId,
          reason: reasonController.text,
          sourceCompanyId: _order.sourceCompanyId,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ordem de Serviço recusada (-30 XP)'),
              backgroundColor: AppColors.warning,
            ),
          );
          final freshDoc = await FirestoreOrderService.getById(
            id: _order.id,
            sourceCompanyId: _order.sourceCompanyId,
          );
          if (mounted) {
            setState(() => _order = freshDoc);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erro ao recusar OS: $e')),
          );
        }
      }
    }
  }

  Widget _buildPhotoThumbnail(String fotoUrl, bool isDark) {
    final isNetwork = fotoUrl.startsWith('http://') || fotoUrl.startsWith('https://');
    return GestureDetector(
      onTap: () => _showImageDialog(fotoUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate700 : AppColors.slate200,
            border: Border.all(color: AppColors.primary, width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              isNetwork
                  ? Image.network(
                      fotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, size: 24, color: AppColors.danger),
                      ),
                    )
                  : Image.file(
                      File(fotoUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, size: 24, color: AppColors.danger),
                      ),
                    ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.zoom_in, color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageDialog(String fotoUrl) {
    final isNetwork = fotoUrl.startsWith('http://') || fotoUrl.startsWith('https://');
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: isNetwork
                    ? Image.network(fotoUrl, fit: BoxFit.contain)
                    : Image.file(File(fotoUrl), fit: BoxFit.contain),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoBadge(String videoUrl, bool isDark) {
    return InkWell(
      onTap: () => _showVideoInfoDialog(videoUrl),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primary),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 6),
            Text(
              'Vídeo Anexado',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.play_circle_fill_rounded, color: AppColors.primary, size: 16),
          ],
        ),
      ),
    );
  }

  void _showVideoInfoDialog(String videoUrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.videocam, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Vídeo da Execução'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Link do Vídeo anexado ao item:'),
            const SizedBox(height: 8),
            SelectableText(
              videoUrl,
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.bodyText.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showEditGeneralInfoModal() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String selectedPriority = _order.priority;
    String selectedType = _order.orderType;
    final descController = TextEditingController(text: _order.problemDescription ?? '');
    final brandController = TextEditingController(text: _order.equipmentBrand ?? '');
    final modelController = TextEditingController(text: _order.equipmentModel ?? '');
    DateTime? selectedDate = _order.dataPrevista;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 24,
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Editar Informações da OS',
                      style: AppTypography.subtitle1.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPriority,
                      decoration: const InputDecoration(labelText: 'Prioridade'),
                      items: const [
                        DropdownMenuItem(value: 'BAIXA', child: Text('BAIXA')),
                        DropdownMenuItem(value: 'MEDIA', child: Text('MÉDIA')),
                        DropdownMenuItem(value: 'ALTA', child: Text('ALTA')),
                      ],
                      onChanged: (val) => setModalState(() => selectedPriority = val ?? selectedPriority),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Tipo de Ordem'),
                      items: const [
                        DropdownMenuItem(value: 'MANUTENCAO', child: Text('Manutenção Preventiva')),
                        DropdownMenuItem(value: 'CONSERTO', child: Text('Conserto / Reparo')),
                        DropdownMenuItem(value: 'OUTROS', child: Text('Outros')),
                      ],
                      onChanged: (val) => setModalState(() => selectedType = val ?? selectedType),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(labelText: 'Descrição do Problema'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: brandController,
                            decoration: const InputDecoration(labelText: 'Marca'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: modelController,
                            decoration: const InputDecoration(labelText: 'Modelo'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Data Prevista'),
                      subtitle: Text(
                        selectedDate != null
                            ? DateFormat('dd/MM/yyyy HH:mm').format(selectedDate!)
                            : 'Nenhuma data agendada',
                      ),
                      trailing: const Icon(Icons.calendar_today, color: AppColors.primary),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime.now(),
                          firstDate: DateTime.now().subtract(const Duration(days: 1)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setModalState(() => selectedDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        Navigator.pop(context);
                        try {
                          await FirestoreOrderService.updateOrderFields(
                            orderId: _order.id,
                            fields: {
                              'prioridade': selectedPriority,
                              'tipo': selectedType,
                              'problemDescription': descController.text.trim(),
                              'equipmentBrand': brandController.text.trim(),
                              'equipmentModel': modelController.text.trim(),
                              if (selectedDate != null)
                                'dataPrevista': selectedDate,
                            },
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Informações atualizadas com sucesso!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Erro ao atualizar: $e'),
                              backgroundColor: AppColors.danger,
                            ),
                          );
                        }
                      },
                      child: const Text('Salvar Alterações', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showEditChecklistModal() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final checklists = await FirestoreChecklistService.getAll();
      if (!mounted) return;
      Navigator.pop(context);

      showModalBottomSheet(
        context: context,
        backgroundColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Alterar Checklist de Manutenção',
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                if (checklists.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Nenhum checklist cadastrado.'),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: checklists.length,
                      itemBuilder: (context, index) {
                        final item = checklists[index];
                        final isSelected = item.id == _order.checklist.id;
                        return ListTile(
                          title: Text(item.nome),
                          subtitle: Text('${item.itens.length} itens'),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle, color: AppColors.primary)
                              : null,
                          onTap: () async {
                            Navigator.pop(context);
                            try {
                              await FirestoreOrderService.updateOrderFields(
                                orderId: _order.id,
                                fields: {
                                  'checklistId': item.id,
                                  'checklist': item.toMap(),
                                  'checklistInstanciado': item.itens
                                      .map((i) => {
                                            'id': i.id,
                                            'descricao': i.descricao,
                                            'obrigatorioFoto': i.obrigatorioFoto,
                                            'completed': false,
                                          })
                                      .toList(),
                                },
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Checklist alterado com sucesso!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erro ao alterar checklist: $e'),
                                  backgroundColor: AppColors.danger,
                                ),
                              );
                            }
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
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar checklists: $e')),
      );
    }
  }

  Future<void> _showEditLocationModal() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationController = TextEditingController(
      text: _order.equipamento.localizacao ?? '',
    );
    final ruaController = TextEditingController(
      text: _order.cliente?.rua ?? '',
    );
    final numeroController = TextEditingController(
      text: _order.cliente?.numero ?? '',
    );
    final bairroController = TextEditingController(
      text: _order.cliente?.bairro ?? '',
    );
    final cidadeController = TextEditingController(
      text: _order.cliente?.cidade ?? '',
    );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDarkTheme : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            top: 24,
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Editar Localização e Endereço',
                  style: AppTypography.subtitle1.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(
                    labelText: 'Localização no Equipamento (Setor / Sala)',
                    hintText: 'Ex: Bloco B - Sala 204',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Endereço do Atendimento / Cliente',
                  style: AppTypography.caption.copyWith(
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: ruaController,
                        decoration: const InputDecoration(labelText: 'Rua / Logradouro'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: numeroController,
                        decoration: const InputDecoration(labelText: 'Nº'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: bairroController,
                        decoration: const InputDecoration(labelText: 'Bairro'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: cidadeController,
                        decoration: const InputDecoration(labelText: 'Cidade'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      final updatedEq = Map<String, dynamic>.from(
                        _order.equipamento.toMap(),
                      );
                      updatedEq['localizacao'] = locationController.text.trim();

                      Map<String, dynamic>? updatedCliente;
                      if (_order.cliente != null) {
                        updatedCliente = Map<String, dynamic>.from(
                          _order.cliente!.toMap(),
                        );
                        updatedCliente['rua'] = ruaController.text.trim();
                        updatedCliente['numero'] = numeroController.text.trim();
                        updatedCliente['bairro'] = bairroController.text.trim();
                        updatedCliente['cidade'] = cidadeController.text.trim();
                      }

                      await FirestoreOrderService.updateOrderFields(
                        orderId: _order.id,
                        fields: {
                          'equipamento': updatedEq,
                          if (updatedCliente != null) 'cliente': updatedCliente,
                        },
                      );

                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Localização atualizada com sucesso!'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Erro ao atualizar localização: $e'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  },
                  child: const Text('Salvar Localização', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        );
      },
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
      final technicians = await FirestoreTechnicianService.getAll();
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

  badge.StatusType _mapStatus(String status) {
    final normalized = status.toLowerCase();
    if (normalized.contains('atras') || normalized.contains('cancel') || normalized.contains('recus') || normalized.contains('fail')) {
      return badge.StatusType.failed;
    } else if (normalized.contains('andamento') || normalized.contains('execu') || normalized.contains('progress')) {
      return badge.StatusType.inProgress;
    } else if (normalized.contains('conclu') || normalized.contains('finaliz') || normalized.contains('complet') || normalized.contains('finish')) {
      return badge.StatusType.completed;
    } else if (normalized.contains('atribu') || normalized.contains('aceit')) {
      return badge.StatusType.assigned;
    }
    return badge.StatusType.pending;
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
    final status = raw.toUpperCase();
    final acc = _order.acceptanceStatus?.toUpperCase();
    switch (status) {
      case 'EM_ANDAMENTO':
      case 'EM_EXECUCAO':
        return l10n.statusInProgress;
      case 'FINALIZADA':
      case 'CONCLUIDA':
        return l10n.statusFinished;
      case 'ATRASADA':
        return l10n.statusOverdue;
      case 'CANCELADA':
        return l10n.statusCancelled;
      case 'ATRIBUIDA':
        if (acc == 'ACEITO') return 'Atribuída (Aceita)';
        if (acc == 'PENDENTE') return 'Pendente Aceite';
        return 'Atribuída';
      case 'PENDENTE_ACEITACAO':
        return 'Pendente Aceite';
      default:
        return l10n.statusPending;
    }
  }
}
