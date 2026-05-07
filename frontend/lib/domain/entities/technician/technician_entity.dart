import 'package:fixit/domain/value_objects/technician_id.dart';
import 'package:fixit/domain/value_objects/expert_score.dart';
import 'package:fixit/domain/value_objects/subscription_type.dart';

class TechnicianEntity {
  final TechnicianId id;
  final String name;
  final String email;
  final String? photoUrl;
  final List<String> specialties;
  final List<String> certifications;
  final ExpertScore expertScore;
  final SubscriptionType subscriptionType;
  final bool isPublic;
  final List<TechnicianId> favoriteTechnicians;

  const TechnicianEntity({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.specialties = const [],
    this.certifications = const [],
    required this.expertScore,
    this.subscriptionType = SubscriptionType.free,
    this.isPublic = true,
    this.favoriteTechnicians = const [],
  });

  bool get isAvailable => subscriptionType != SubscriptionType.free;

  TechnicianEntity copyWith({
    TechnicianId? id,
    String? name,
    String? email,
    String? photoUrl,
    List<String>? specialties,
    List<String>? certifications,
    ExpertScore? expertScore,
    SubscriptionType? subscriptionType,
    bool? isPublic,
    List<TechnicianId>? favoriteTechnicians,
  }) {
    return TechnicianEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      specialties: specialties ?? this.specialties,
      certifications: certifications ?? this.certifications,
      expertScore: expertScore ?? this.expertScore,
      subscriptionType: subscriptionType ?? this.subscriptionType,
      isPublic: isPublic ?? this.isPublic,
      favoriteTechnicians: favoriteTechnicians ?? this.favoriteTechnicians,
    );
  }
}