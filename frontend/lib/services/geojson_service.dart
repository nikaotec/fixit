import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_helper.dart';

/// Serviço de GeoJSON para plantas industriais da empresa.
/// Lê o campo `geojson_local` do documento da empresa e converte
/// para estrutura utilizável pelo flutter_map.
class GeoJsonService {
  static const String _cacheKey = 'company_geojson';

  GeoJsonService._();

  /// Retorna o mapa GeoJSON da empresa, com fallback para cache local.
  static Future<Map<String, dynamic>?> getCompanyGeoJson() async {
    try {
      final companyRef = await FirestoreHelper.companyRef();
      final doc = await companyRef.get();
      final data = doc.data() as Map<String, dynamic>?;

      if (data == null) return _getCached();

      final raw = data['geojson_local'];
      if (raw == null) return _getCached();

      // geojson_local pode ser String JSON ou Map direto
      final Map<String, dynamic> geoJson = raw is String
          ? jsonDecode(raw) as Map<String, dynamic>
          : raw as Map<String, dynamic>;

      // Persiste em cache para uso offline
      await _saveCache(geoJson);
      return geoJson;
    } catch (_) {
      // Sem conexão — retorna cache
      return _getCached();
    }
  }

  /// Atualiza o geojson_local da empresa no Firestore.
  static Future<void> updateCompanyGeoJson(Map<String, dynamic> geoJson) async {
    final companyRef = await FirestoreHelper.companyRef();
    await companyRef.update({'geojson_local': geoJson});
    await _saveCache(geoJson);
  }

  // --- Cache local via SharedPreferences ---

  static Future<Map<String, dynamic>?> _getCached() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached == null) return null;
    return jsonDecode(cached) as Map<String, dynamic>;
  }

  static Future<void> _saveCache(Map<String, dynamic> geoJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(geoJson));
  }

  /// Extrai lista de coordenadas de um GeoJSON FeatureCollection (Polygon/LineString).
  static List<List<List<double>>> extractCoordinates(
    Map<String, dynamic> geoJson,
  ) {
    final features = geoJson['features'] as List<dynamic>? ?? [];
    final result = <List<List<double>>>[];

    for (final feature in features) {
      final geometry = feature['geometry'] as Map<String, dynamic>?;
      if (geometry == null) continue;

      final coords = geometry['coordinates'];
      final type = geometry['type'] as String? ?? '';

      if (type == 'Polygon' && coords is List) {
        for (final ring in coords) {
          final points = (ring as List)
              .map<List<double>>(
                (p) => [(p[0] as num).toDouble(), (p[1] as num).toDouble()],
              )
              .toList();
          result.add(points);
        }
      } else if (type == 'LineString' && coords is List) {
        final points = coords
            .map<List<double>>(
              (p) => [(p[0] as num).toDouble(), (p[1] as num).toDouble()],
            )
            .toList();
        result.add(points);
      }
    }

    return result;
  }
}
