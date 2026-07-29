import 'package:flutter_test/flutter_test.dart';
import 'package:fixit/models/company_subscription.dart';
import 'package:fixit/services/saas_manager.dart';

void main() {
  group('SaaSManager tests', () {
    test('Free Plan - limits checks', () {
      const freeSub = CompanySubscriptionModel(
        planType: SaaSPlan.free,
        status: 'active',
      );

      // Limites de Equipamentos
      expect(SaaSManager.canCreateEquipment(freeSub, 0), isTrue);
      expect(SaaSManager.canCreateEquipment(freeSub, 1), isTrue);
      expect(SaaSManager.canCreateEquipment(freeSub, 2), isFalse);

      // Limites de Ordens de Serviço
      expect(SaaSManager.canCreateServiceOrder(freeSub, 0), isTrue);
      expect(SaaSManager.canCreateServiceOrder(freeSub, 4), isTrue);
      expect(SaaSManager.canCreateServiceOrder(freeSub, 5), isFalse);

      // Features bloqueadas
      expect(SaaSManager.hasFeatureAccess(freeSub, 'ai_summaries'), isFalse);
      expect(SaaSManager.hasFeatureAccess(freeSub, 'gps_bypass'), isFalse);
      expect(SaaSManager.hasFeatureAccess(freeSub, 'tracking_links'), isFalse);
      expect(SaaSManager.hasFeatureAccess(freeSub, 'custom_logo'), isFalse);
    });

    test('Pro Plan - limits checks', () {
      const proSub = CompanySubscriptionModel(
        planType: SaaSPlan.pro,
        status: 'active',
      );

      // Sem limites para Equipamentos e Ordens
      expect(SaaSManager.canCreateEquipment(proSub, 100), isTrue);
      expect(SaaSManager.canCreateServiceOrder(proSub, 100), isTrue);

      // Features liberadas/bloqueadas
      expect(SaaSManager.hasFeatureAccess(proSub, 'ai_summaries'), isTrue);
      expect(SaaSManager.hasFeatureAccess(proSub, 'gps_bypass'), isTrue);
      expect(SaaSManager.hasFeatureAccess(proSub, 'tracking_links'), isFalse);
      expect(SaaSManager.hasFeatureAccess(proSub, 'custom_logo'), isFalse);
    });

    test('Business Plan - limits checks', () {
      const businessSub = CompanySubscriptionModel(
        planType: SaaSPlan.business,
        status: 'active',
      );

      // Tudo liberado
      expect(SaaSManager.canCreateEquipment(businessSub, 1000), isTrue);
      expect(SaaSManager.canCreateServiceOrder(businessSub, 1000), isTrue);
      expect(SaaSManager.hasFeatureAccess(businessSub, 'ai_summaries'), isTrue);
      expect(SaaSManager.hasFeatureAccess(businessSub, 'gps_bypass'), isTrue);
      expect(SaaSManager.hasFeatureAccess(businessSub, 'tracking_links'), isTrue);
      expect(SaaSManager.hasFeatureAccess(businessSub, 'custom_logo'), isTrue);
    });
  });
}
