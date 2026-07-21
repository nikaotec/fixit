import '../models/company_subscription.dart';

class SaaSManager {
  /// Verifica se a empresa pode cadastrar mais um equipamento
  static bool canCreateEquipment(CompanySubscriptionModel sub, int currentCount) {
    if (sub.planType == SaaSPlan.free) {
      return currentCount < 2;
    }
    return true;
  }

  /// Verifica se a empresa pode criar mais uma ordem de serviço
  static bool canCreateServiceOrder(CompanySubscriptionModel sub, int currentCount) {
    if (sub.planType == SaaSPlan.free) {
      return currentCount < 5;
    }
    return true;
  }

  /// Verifica acesso a features específicas baseando-se no plano contratado
  static bool hasFeatureAccess(CompanySubscriptionModel sub, String featureName) {
    switch (featureName) {
      case 'ai_summaries':
        // Resumos por IA exigem plano Pro ou Business
        return sub.planType == SaaSPlan.pro || sub.planType == SaaSPlan.business;
      case 'gps_bypass':
        // Bypass manual do GPS exige plano Pro ou Business
        return sub.planType == SaaSPlan.pro || sub.planType == SaaSPlan.business;
      case 'tracking_links':
        // Links de rastreamento para clientes exigem plano Business
        return sub.planType == SaaSPlan.business;
      case 'custom_logo':
        // Logotipo customizado no PDF exige plano Business
        return sub.planType == SaaSPlan.business;
      default:
        return false;
    }
  }

  /// Retorna a mensagem amigável de restrição do plano
  static String getFeatureLimitLabel(String featureName) {
    switch (featureName) {
      case 'ai_summaries':
        return 'Resumos por Inteligência Artificial estão disponíveis a partir do plano Profissional.';
      case 'gps_bypass':
        return 'Iniciar manutenções manualmente sem geolocalização exige o plano Profissional.';
      case 'tracking_links':
        return 'Links de rastreamento em tempo real para os clientes exigem o plano Corporativo.';
      case 'custom_logo':
        return 'O uso de logotipo personalizado nos relatórios exige o plano Corporativo.';
      case 'equipment_limit':
        return 'O limite de cadastro do plano Gratuito é de até 2 equipamentos.';
      case 'order_limit':
        return 'O limite de ordens de serviço do plano Gratuito é de até 5.';
      default:
        return 'Este é um recurso premium disponível nos planos pagos.';
    }
  }
}
