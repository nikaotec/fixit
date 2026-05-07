import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/domain/entities/technician/technician_entity.dart';
import 'package:fixit/domain/value_objects/technician_id.dart';
import 'package:fixit/domain/value_objects/expert_score.dart';
import 'package:fixit/domain/value_objects/subscription_type.dart';

class TechnicianMapper {
  static TechnicianEntity fromMap(Map<String, dynamic> map, String docId) {
    final favList = (map['favoriteTechnicians'] as List<dynamic>? ?? [])
        .map((id) => TechnicianId(id.toString()))
        .toList();

    return TechnicianEntity(
      id: TechnicianId(map['id']?.toString() ?? docId),
      name: map['nome'] ?? map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'] ?? map['fotoUrl'],
      specialties: (map['specialties'] ?? map['especialidades'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      certifications:
          (map['certifications'] ?? map['certificacoes'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
      expertScore: ExpertScore(
        rating: (map['expertScore'] ?? map['pontuacaoExpert'] as num?)?.toDouble() ?? 0.0,
      ),
      subscriptionType: SubscriptionType.fromString(
        map['subscriptionType'] ?? map['tipoAssinatura'] ?? 'free',
      ),
      isPublic: map['isPublic'] ?? map['publico'] ?? true,
      favoriteTechnicians: favList,
    );
  }

  static Map<String, dynamic> toMap(TechnicianEntity technician) {
    return {
      'id': technician.id.value,
      'nome': technician.name,
      'email': technician.email,
      if (technician.photoUrl != null) 'photoUrl': technician.photoUrl,
      'specialties': technician.specialties,
      'certifications': technician.certifications,
      'expertScore': technician.expertScore.rating,
      'subscriptionType': technician.subscriptionType.value,
      'isPublic': technician.isPublic,
      'favoriteTechnicians': technician.favoriteTechnicians
          .map((id) => id.value)
          .toList(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic> toUpdateMap(TechnicianEntity technician) {
    return {
      'nome': technician.name,
      if (technician.photoUrl != null) 'photoUrl': technician.photoUrl,
      'specialties': technician.specialties,
      'certifications': technician.certifications,
      'expertScore': technician.expertScore.rating,
      'subscriptionType': technician.subscriptionType.value,
      'isPublic': technician.isPublic,
      'favoriteTechnicians': technician.favoriteTechnicians
          .map((id) => id.value)
          .toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}