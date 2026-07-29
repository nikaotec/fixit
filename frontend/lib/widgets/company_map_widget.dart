import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import '../services/geojson_service.dart';
import '../theme/app_colors.dart';

/// Widget de mapa com plantas industriais da empresa.
///
/// Funcionalidades:
/// - Tile caching offline via FMTC (pré-carrega área sem internet)
/// - Camadas vetoriais GeoJSON (Polygon + LineString)
/// - Marcador central configurável
class CompanyMapWidget extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  final double initialZoom;
  final double? markerLat;
  final double? markerLng;
  final String? markerLabel;
  final double height;

  const CompanyMapWidget({
    super.key,
    required this.initialLat,
    required this.initialLng,
    this.initialZoom = 17.0,
    this.markerLat,
    this.markerLng,
    this.markerLabel,
    this.height = 300,
  });

  @override
  State<CompanyMapWidget> createState() => _CompanyMapWidgetState();
}

class _CompanyMapWidgetState extends State<CompanyMapWidget> {
  static const String _storeName = 'fixit_tiles';
  Map<String, dynamic>? _geoJson;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initFmtc();
    _loadGeoJson();
  }

  Future<void> _initFmtc() async {
    await FMTCObjectBoxBackend().initialise();
    final store = FMTCStore(_storeName);
    await store.manage.create();
  }

  Future<void> _loadGeoJson() async {
    final data = await GeoJsonService.getCompanyGeoJson();
    if (mounted) {
      setState(() {
        _geoJson = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(widget.initialLat, widget.initialLng),
                  initialZoom: widget.initialZoom,
                ),
                children: [
                  // Tile layer com cache offline FMTC v10 API
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    tileProvider: FMTCTileProvider(
                      stores: {
                        _storeName: BrowseStoreStrategy.readUpdateCreate,
                      },
                    ),
                    userAgentPackageName: 'com.fixit.app',
                  ),

                  // Camadas GeoJSON (polígonos e linhas)
                  if (_geoJson != null) ..._buildGeoJsonLayers(),

                  // Marcador do equipamento
                  if (widget.markerLat != null && widget.markerLng != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(widget.markerLat!, widget.markerLng!),
                          width: 48,
                          height: 48,
                          child: _buildMarker(),
                        ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildGeoJsonLayers() {
    if (_geoJson == null) return [];
    final coordGroups = GeoJsonService.extractCoordinates(_geoJson!);
    if (coordGroups.isEmpty) return [];

    return [
      PolygonLayer(
        polygons: coordGroups.map((coords) {
          final points = coords.map((c) => LatLng(c[1], c[0])).toList();
          return Polygon(
            points: points,
            color: AppColors.primary.withValues(alpha: 0.15),
            borderColor: AppColors.primary,
            borderStrokeWidth: 2,
          );
        }).toList(),
      ),
    ];
  }

  Widget _buildMarker() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.build, color: Colors.white, size: 16),
        ),
        if (widget.markerLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 4),
              ],
            ),
            child: Text(
              widget.markerLabel!,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }
}
