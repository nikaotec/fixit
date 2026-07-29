import 'package:fixit/domain/entities/equipment/equipment_entity.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/equipment_id.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';

class EquipmentMapper {
  static EquipmentEntity fromMap(Map<String, dynamic> map, String docId) {
    Geolocation? geo;
    final geoMap = map['geolocation'] as Map<String, dynamic>?;
    if (geoMap != null) {
      geo = Geolocation(
        latitude: (geoMap['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (geoMap['longitude'] as num?)?.toDouble() ?? 0.0,
      );
    }

    return EquipmentEntity(
      id: EquipmentId(map['id']?.toString() ?? docId),
      name: map['name'] ?? '',
      code: map['code'] ?? '',
      qrCode: map['qrCode'] ?? map['code'] ?? '',
      location: map['location'],
      geolocation: geo,
      imageUrl: map['imageUrl'],
      clientId: map['clientId'] != null ? ClientId(map['clientId'].toString()) : null,
      healthScore: map['healthScore'] as int?,
    );
  }

  static Map<String, dynamic> toMap(EquipmentEntity equipment) {
    return {
      'id': equipment.id.value,
      'name': equipment.name,
      'code': equipment.code,
      'qrCode': equipment.qrCode,
      if (equipment.location != null) 'location': equipment.location,
      if (equipment.geolocation != null)
        'geolocation': {
          'latitude': equipment.geolocation!.latitude,
          'longitude': equipment.geolocation!.longitude,
        },
      if (equipment.imageUrl != null) 'imageUrl': equipment.imageUrl,
      if (equipment.clientId != null) 'clientId': equipment.clientId!.value,
      if (equipment.healthScore != null) 'healthScore': equipment.healthScore,
    };
  }
}

  