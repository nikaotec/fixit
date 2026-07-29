import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum SubscriptionType { free, pro, business }

class UserProfileModel {
  final String uid;
  final String name;
  final String email;
  final String bio;
  final String? photoUrl;
  final List<String> specialties;
  final List<String> certifications;
  final double rating;
  final SubscriptionType subscriptionType;
  final String subscriptionStatus;
  final DateTime? subscriptionExpiresAt;
  final String? customLogoUrl;
  final bool isPublic;
  final List<String> favoriteTechnicianUids;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfileModel({
    required this.uid,
    required this.name,
    required this.email,
    this.bio = '',
    this.photoUrl,
    this.specialties = const [],
    this.certifications = const [],
    this.rating = 0.0,
    this.subscriptionType = SubscriptionType.free,
    this.subscriptionStatus = 'active',
    this.subscriptionExpiresAt,
    this.customLogoUrl,
    this.isPublic = true,
    this.favoriteTechnicianUids = const [],
    this.createdAt,
    this.updatedAt,
  });

  UserProfileModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? bio,
    String? photoUrl,
    List<String>? specialties,
    List<String>? certifications,
    double? rating,
    SubscriptionType? subscriptionType,
    String? subscriptionStatus,
    DateTime? subscriptionExpiresAt,
    String? customLogoUrl,
    bool? isPublic,
    List<String>? favoriteTechnicianUids,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      specialties: specialties ?? this.specialties,
      certifications: certifications ?? this.certifications,
      rating: rating ?? this.rating,
      subscriptionType: subscriptionType ?? this.subscriptionType,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionExpiresAt:
          subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      customLogoUrl: customLogoUrl ?? this.customLogoUrl,
      isPublic: isPublic ?? this.isPublic,
      favoriteTechnicianUids:
          favoriteTechnicianUids ?? this.favoriteTechnicianUids,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'bio': bio,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'specialties': specialties,
      'certifications': certifications,
      'rating': rating,
      'subscriptionType': subscriptionType.name,
      'subscriptionStatus': subscriptionStatus,
      if (subscriptionExpiresAt != null)
        'subscriptionExpiresAt': subscriptionExpiresAt?.toIso8601String(),
      if (customLogoUrl != null) 'customLogoUrl': customLogoUrl,
      'isPublic': isPublic,
      'favoriteTechnicianUids': favoriteTechnicianUids,
      if (createdAt != null) 'createdAt': createdAt?.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory UserProfileModel.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    SubscriptionType parsedSub = SubscriptionType.free;
    final subStr = map['subscriptionType']?.toString().toLowerCase();
    if (subStr == 'pro') {
      parsedSub = SubscriptionType.pro;
    } else if (subStr == 'business') {
      parsedSub = SubscriptionType.business;
    }

    return UserProfileModel(
      uid: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      bio: map['bio'] ?? '',
      photoUrl: map['photoUrl'],
      specialties: List<String>.from(map['specialties'] ?? []),
      certifications: List<String>.from(map['certifications'] ?? []),
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      subscriptionType: parsedSub,
      subscriptionStatus: map['subscriptionStatus'] ?? 'active',
      subscriptionExpiresAt: map['subscriptionExpiresAt'] is Timestamp
          ? (map['subscriptionExpiresAt'] as Timestamp).toDate()
          : (map['subscriptionExpiresAt'] is String
              ? DateTime.tryParse(map['subscriptionExpiresAt'])
              : null),
      customLogoUrl: map['customLogoUrl'],
      isPublic: map['isPublic'] ?? true,
      favoriteTechnicianUids: List<String>.from(
        map['favoriteTechnicianUids'] ?? [],
      ),
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] is String
                ? DateTime.tryParse(map['createdAt'])
                : null),
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : (map['updatedAt'] is String
                ? DateTime.tryParse(map['updatedAt'])
                : null),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfileModel &&
        other.uid == uid &&
        other.name == name &&
        other.email == email &&
        other.bio == bio &&
        other.photoUrl == photoUrl &&
        listEquals(other.specialties, specialties) &&
        listEquals(other.certifications, certifications) &&
        other.rating == rating &&
        other.subscriptionType == subscriptionType &&
        other.customLogoUrl == customLogoUrl &&
        other.isPublic == isPublic;
  }

  @override
  int get hashCode {
    return Object.hash(
      uid,
      name,
      email,
      bio,
      photoUrl,
      Object.hashAll(specialties),
      Object.hashAll(certifications),
      rating,
      subscriptionType,
      customLogoUrl,
      isPublic,
    );
  }
}
