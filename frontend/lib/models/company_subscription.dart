import 'package:cloud_firestore/cloud_firestore.dart';

enum SaaSPlan { free, pro, business }

class CompanySubscriptionModel {
  final SaaSPlan planType;
  final String status;
  final DateTime? expiresAt;
  final String? stripeCustomerId;
  final String? customLogoUrl;

  const CompanySubscriptionModel({
    this.planType = SaaSPlan.free,
    this.status = 'active',
    this.expiresAt,
    this.stripeCustomerId,
    this.customLogoUrl,
  });

  bool get isPremiumActive {
    if (planType == SaaSPlan.free) return false;
    if (status != 'active') return false;
    if (expiresAt != null && expiresAt!.isBefore(DateTime.now())) return false;
    return true;
  }

  CompanySubscriptionModel copyWith({
    SaaSPlan? planType,
    String? status,
    DateTime? expiresAt,
    String? stripeCustomerId,
    String? customLogoUrl,
  }) {
    return CompanySubscriptionModel(
      planType: planType ?? this.planType,
      status: status ?? this.status,
      expiresAt: expiresAt ?? this.expiresAt,
      stripeCustomerId: stripeCustomerId ?? this.stripeCustomerId,
      customLogoUrl: customLogoUrl ?? this.customLogoUrl,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'planType': planType.name,
      'status': status,
      if (expiresAt != null) 'expiresAt': expiresAt?.toIso8601String(),
      if (stripeCustomerId != null) 'stripeCustomerId': stripeCustomerId,
      if (customLogoUrl != null) 'customLogoUrl': customLogoUrl,
    };
  }

  factory CompanySubscriptionModel.fromMap(Map<String, dynamic> map) {
    SaaSPlan parsedPlan = SaaSPlan.free;
    final planStr = map['planType']?.toString().toLowerCase();
    if (planStr == 'pro') {
      parsedPlan = SaaSPlan.pro;
    } else if (planStr == 'business') {
      parsedPlan = SaaSPlan.business;
    }

    DateTime? parsedExpiresAt;
    if (map['expiresAt'] != null) {
      if (map['expiresAt'] is Timestamp) {
        parsedExpiresAt = (map['expiresAt'] as Timestamp).toDate();
      } else if (map['expiresAt'] is String) {
        parsedExpiresAt = DateTime.tryParse(map['expiresAt'] as String);
      }
    }

    return CompanySubscriptionModel(
      planType: parsedPlan,
      status: map['status'] ?? 'active',
      expiresAt: parsedExpiresAt,
      stripeCustomerId: map['stripeCustomerId'],
      customLogoUrl: map['customLogoUrl'],
    );
  }

  factory CompanySubscriptionModel.empty() {
    return const CompanySubscriptionModel(
      planType: SaaSPlan.free,
      status: 'active',
    );
  }
}
