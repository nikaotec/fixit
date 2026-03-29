import 'firestore_helper.dart';

class ExpertScoreService {
  /// Retrieves the gamification stats for a given technician
  /// In a production environment with strict security, this logic should
  /// reside in a Firebase Cloud Function. Here, it is read-only aggregated on the client.
  Future<Map<String, dynamic>> getTechnicianStats(String technicianId) async {
    try {
      final companyRef = await FirestoreHelper.companyRef();
      final querySnapshot = await companyRef
          .collection('serviceOrders')
          .where('technicianId', isEqualTo: technicianId)
          .where('status', isEqualTo: 'CONCLUIDA')
          .get();

      int totalCompleted = querySnapshot.docs.length;
      Map<String, int> categoriesCount = {};

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final String category = data['tipo'] ?? 'Geral';
        categoriesCount[category] = (categoriesCount[category] ?? 0) + 1;
      }

      // Generate dynamic badges based on thresholds
      // e.g., 50 specific OSs = "Verificado em X"
      List<String> awardedBadges = [];
      if (totalCompleted >= 100) {
        awardedBadges.add('Mestre FixIt');
      }

      categoriesCount.forEach((cat, count) {
        if (count >= 20) {
          awardedBadges.add('Especialista em $cat');
        }
      });

      return {
        'totalCompleted': totalCompleted,
        'categoriesCount': categoriesCount,
        'awardedBadges': awardedBadges,
      };
    } catch (e) {
      print('Error calculating expert score: $e');
      return {
        'totalCompleted': 0,
        'categoriesCount': <String, int>{},
        'awardedBadges': <String>[],
      };
    }
  }
}
