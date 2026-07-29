import 'package:url_launcher/url_launcher.dart';

class AffiliateSearchService {
  // Configuração básica. Expansível no futuro para pegar do Firestore/Config.
  static const bool useAffiliateMode = true;
  static const String mercadolivreAffiliateTag = 'fixitapp-20'; // Placeholder
  static const String amazonAffiliateTag = 'fixitapp-20'; // Placeholder

  static Future<void> searchMercadoLivre(String tag, String partName) async {
    final query = Uri.encodeComponent('$tag $partName peça');
    // Generico para Brasil. Modificável para LATAM
    String url = 'https://lista.mercadolivre.com.br/$query';

    if (useAffiliateMode) {
      url += '#ajustar-tracking-tag';
    }

    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> searchAmazon(String tag, String partName) async {
    final query = Uri.encodeComponent('$tag $partName part');
    String url = 'https://www.amazon.com.br/s?k=$query';

    if (useAffiliateMode) {
      url += '&tag=$amazonAffiliateTag';
    }

    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> searchAliExpress(String tag, String partName) async {
    final query = Uri.encodeComponent('$tag $partName');
    // Global search
    String url = 'https://www.aliexpress.com/wholesale?SearchText=$query';

    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }
}
