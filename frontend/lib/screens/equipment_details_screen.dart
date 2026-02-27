import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../l10n/app_localizations.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/equipment_qr_dialog.dart';

class EquipmentDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> equipmentMap;

  const EquipmentDetailsScreen({super.key, required this.equipmentMap});

  @override
  State<EquipmentDetailsScreen> createState() => _EquipmentDetailsScreenState();
}

class _EquipmentDetailsScreenState extends State<EquipmentDetailsScreen> {
  late Equipamento _equipment;
  late final FMTCStore _store;

  @override
  void initState() {
    super.initState();
    _equipment = Equipamento.fromMap(
      widget.equipmentMap,
      widget.equipmentMap['id'] ?? '',
    );
    _store = FMTCStore('mapStore');
    _manageStore();
  }

  Future<void> _manageStore() async {
    final managed = _store.manage;
    if (!(await managed.ready)) {
      await managed.create();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          l10n.equipmentInventory,
          style: AppTypography.headline3.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(
          color: isDark ? Colors.white : AppColors.textPrimary,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInfoCard(isDark, l10n),
            const SizedBox(height: 24),
            _buildMapCard(isDark, l10n),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: NeumorphicButton(
            onPressed: () {
              EquipmentQrDialog.show(context, widget.equipmentMap);
            },
            isPrimary: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.qr_code, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  l10n.generateQr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(bool isDark, AppLocalizations l10n) {
    return NeumorphicContainer(
      color: isDark ? const Color(0xFF1E2A37) : Colors.white,
      padding: const EdgeInsets.all(20),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C3B4E) : AppColors.slate100,
                  borderRadius: BorderRadius.circular(12),
                  image: _equipment.imageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(_equipment.imageUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _equipment.imageUrl == null
                    ? const Icon(
                        Icons.inventory_2,
                        color: Color(0xFF92ADC9),
                        size: 32,
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _equipment.nome,
                      style: AppTypography.headline3.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cód: ${_equipment.codigo}',
                      style: AppTypography.bodyTextSmall.copyWith(
                        color: const Color(0xFF92ADC9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFF2C3B4E)),
          const SizedBox(height: 16),
          _buildInfoRow(
            Icons.business,
            'Cliente',
            _equipment.cliente?.nome ?? 'Não associado',
            isDark,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.location_on,
            'Localização',
            _equipment.localizacao ?? 'Não informada',
            isDark,
          ),
          if (_equipment.healthScore != null) ...[
            const SizedBox(height: 20),
            const Divider(color: Color(0xFF2C3B4E)),
            const SizedBox(height: 16),
            _buildHealthScore(isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildHealthScore(bool isDark) {
    if (_equipment.healthScore == null) return const SizedBox.shrink();

    final score = _equipment.healthScore!.toDouble();
    Color scoreColor = AppColors.success;
    if (score <= 60) {
      scoreColor = AppColors.danger;
    } else if (score <= 80) {
      scoreColor = AppColors.warning;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Health Score (MTBF)',
          style: AppTypography.subtitle2.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: score / 100,
                  minHeight: 12,
                  backgroundColor: isDark
                      ? const Color(0xFF2C3B4E)
                      : AppColors.slate200,
                  valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${score.toInt()}/100',
              style: AppTypography.headline3.copyWith(
                color: scoreColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (score <= 60) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.danger,
                size: 16,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Risco de falha elevado. Sugerida revisão do equipamento.',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF92ADC9)),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.captionSmall.copyWith(
                color: const Color(0xFF92ADC9),
              ),
            ),
            Text(
              value,
              style: AppTypography.bodyTextSmall.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMapCard(bool isDark, AppLocalizations l10n) {
    if (_equipment.latitude == null || _equipment.longitude == null) {
      return NeumorphicContainer(
        color: isDark ? const Color(0xFF1E2A37) : Colors.white,
        padding: const EdgeInsets.all(20),
        borderRadius: 16,
        child: Column(
          children: [
            const Icon(Icons.location_off, color: Color(0xFF92ADC9), size: 48),
            const SizedBox(height: 16),
            Text(
              'Localização GPS não cadastrada para este ativo.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyTextSmall.copyWith(
                color: const Color(0xFF92ADC9),
              ),
            ),
          ],
        ),
      );
    }

    final coordinates = LatLng(_equipment.latitude!, _equipment.longitude!);

    return NeumorphicContainer(
      color: isDark ? const Color(0xFF1E2A37) : Colors.white,
      padding: const EdgeInsets.all(8),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 8, bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.map, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Mapa de Localização (Offline Ready)',
                  style: AppTypography.subtitle2.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 250,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: coordinates,
                  initialZoom: 16.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.nikaotec.fixit',
                    // ignore: deprecated_member_use
                    tileProvider: _store.getTileProvider(),
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: coordinates,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.danger,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
