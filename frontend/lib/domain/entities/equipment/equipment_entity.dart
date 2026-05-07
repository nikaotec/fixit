import 'package:fixit/domain/value_objects/equipment_id.dart';
import 'package:fixit/domain/value_objects/client_id.dart';
import 'package:fixit/domain/value_objects/geolocation.dart';

class EquipmentEntity {
  final EquipmentId id;
  final String name;
  final String code;
  final String qrCode;
  final String? location;
  final Geolocation? geolocation;
  final String? imageUrl;
  final ClientId? clientId;
  final int? healthScore;

  const EquipmentEntity({
    required this.id,
    required this.name,
    required this.code,
    required this.qrCode,
    this.location,
    this.geolocation,
    this.imageUrl,
    this.clientId,
    this.healthScore,
  });

  bool get isValid => name.isNotEmpty && code.isNotEmpty && id.isValid;

  EquipmentEntity copyWith({
    EquipmentId? id,
    String? name,
    String? code,
    String? qrCode,
    String? location,
    Geolocation? geolocation,
    String? imageUrl,
    ClientId? clientId,
    int? healthScore,
  }) {
    return EquipmentEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      qrCode: qrCode ?? this.qrCode,
      location: location ?? this.location,
      geolocation: geolocation ?? this.geolocation,
      imageUrl: imageUrl ?? this.imageUrl,
      clientId: clientId ?? this.clientId,
      healthScore: healthScore ?? this.healthScore,
    );
  }
}