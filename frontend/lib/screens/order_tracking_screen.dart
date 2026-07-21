import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:fixit/theme/app_colors.dart';
import 'package:fixit/theme/app_typography.dart';
import 'package:fixit/data/repositories/tracking_repository.dart';
import 'package:fixit/core/di/injection.dart';
import 'package:fixit/models/order_event.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  final String trackingHash;

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    required this.trackingHash,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  MqttClient? _mqttClient;
  LatLng? _technicianLocation;
  String _status = 'Conectando...';
  int? _etaMinutes;
  List<OrderEvent> _history = [];
  bool _isConnected = false;
  Timer? _historyRefresh;

  static const String _brokerHost = 'broker.hivemq.com';
  static const int _brokerPort = 1883;

  @override
  void initState() {
    super.initState();
    _connectMQTT();
    _loadHistory();
    _historyRefresh = Timer.periodic(const Duration(seconds: 30), (_) => _loadHistory());
  }

  Future<void> _loadHistory() async {
    try {
      final repo = getIt<TrackingRepository>();
      final events = await repo.getOrderHistory(widget.orderId);
      if (mounted) {
        setState(() {
          _history = events;
        });
      }
    } catch (_) {}
  }

  Future<void> _connectMQTT() async {
    try {
      _mqttClient = MqttClient(
        _brokerHost,
        'fixit_client_${DateTime.now().millisecondsSinceEpoch}',
      );

      _mqttClient!.port = _brokerPort;

      _mqttClient!.connectionMessage = MqttConnectMessage()
          .withClientIdentifier('fixit_client_${widget.orderId}')
          .startClean();

      final conn = await _mqttClient!.connect();

      if (conn != null && conn.state == MqttConnectionState.connected) {
        setState(() {
          _isConnected = true;
          _status = 'Aguardando localização...';
        });

        final topic = 'fixit/orders/${widget.orderId}/location';
        _mqttClient!.subscribe(topic, MqttQos.atLeastOnce);

        _mqttClient!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
          for (final msg in messages) {
            final payload = msg.payload as MqttPublishMessage;
            final payloadBytes = payload.payload.message;
            final data = jsonDecode(String.fromCharCodes(payloadBytes)) as Map<String, dynamic>;

            if (mounted) {
              setState(() {
                _technicianLocation = LatLng(
                  (data['lat'] as num).toDouble(),
                  (data['lng'] as num).toDouble(),
                );
                _etaMinutes = data['eta'] as int?;
                _status = _getStatusText(data['status'] ?? 'unknown');
              });
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = 'Erro de conexão';
        });
      }
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'en_route':
        return 'Técnico a caminho';
      case 'arrived':
        return 'Técnico chegou';
      case 'completed':
        return 'Serviço concluído';
      default:
        return 'Aguardando...';
    }
  }

  @override
  void dispose() {
    _historyRefresh?.cancel();
    _mqttClient?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight;
    final cardBorder = isDark ? AppColors.borderLightDark : AppColors.borderLight;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.slate300 : AppColors.slate600;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Acompanhamento'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: cardBorder, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isConnected ? AppColors.success : AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _status,
                          style: AppTypography.bodyTextSmall.copyWith(
                            color: textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_etaMinutes != null && _etaMinutes! > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Chegada estimada em $_etaMinutes minutos',
                            style: AppTypography.captionSmall.copyWith(
                              color: textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cardBorder, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _technicianLocation ?? const LatLng(-23.5, -46.6),
                    initialZoom: 14,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: isDark
                          ? 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png'
                          : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.fixit.app',
                    ),
                    if (_technicianLocation != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _technicianLocation!,
                            width: 48,
                            height: 48,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.engineering,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Container(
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
                    'HISTÓRICO DE ATENDIMENTO',
                    style: AppTypography.overline.copyWith(
                      color: textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_history.isEmpty)
                    Text(
                      'Aguardando início do atendimento para registro de eventos.',
                      style: AppTypography.captionSmall.copyWith(
                        color: textSecondary,
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _history.take(4).length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final event = _history[index];
                        final eventLabel = _getEventLabel(event);
                        final timeStr = DateFormat('HH:mm').format(event.timestamp);

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                const SizedBox(height: 4),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                eventLabel,
                                style: AppTypography.bodyTextSmall.copyWith(
                                  color: textPrimary,
                                  fontWeight: index == 0 ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                            Text(
                              timeStr,
                              style: AppTypography.captionSmall.copyWith(
                                color: textSecondary,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getEventLabel(OrderEvent event) {
    switch (event.type) {
      case 'ORDER_CREATED':
        return 'Solicitação de serviço registrada';
      case 'STATUS_CHANGED':
        final newStatus = event.payload?['status'] ?? 'atualizado';
        return 'Status alterado para ${newStatus.toString().toLowerCase()}';
      case 'TECHNICIAN_ASSIGNED':
        return 'Técnico responsável atribuído';
      case 'CHECKLIST_ITEM_UPDATED':
        return 'Etapa do checklist atualizada';
      case 'PHOTO_UPLOADED':
        return 'Foto de evidência anexada';
      case 'EXECUTION_STARTED':
        return 'Manutenção em andamento no local';
      case 'EXECUTION_COMPLETED':
        return 'Manutenção concluída pelo técnico';
      default:
        return 'Evento de progresso registrado';
    }
  }
}