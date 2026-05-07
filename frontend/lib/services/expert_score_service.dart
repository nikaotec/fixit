import 'firestore_helper.dart';

class ExpertScoreService {
  static const Map<String, int> levelThresholds = {
    'Novato': 0,
    'Aprendiz': 10,
    'Técnico': 25,
    'Especialista': 50,
    'Expert': 100,
    'Mestre': 200,
    'Lenda': 500,
  };

  static const Map<String, int> categoryThresholds = {
    'MANUTENCAO': 10,
    'INSPECAO': 10,
    'INSTALACAO': 10,
    'EMERGENCIA': 15,
  };

  static String getLevel(int totalCompleted) {
    String currentLevel = 'Novato';
    for (var entry in levelThresholds.entries) {
      if (totalCompleted >= entry.value) {
        currentLevel = entry.key;
      }
    }
    return currentLevel;
  }

  static int getNextLevelThreshold(int totalCompleted) {
    for (var threshold in levelThresholds.values) {
      if (totalCompleted < threshold) {
        return threshold;
      }
    }
    return totalCompleted;
  }

  static Future<Map<String, dynamic>> getTechnicianStats(
    String technicianId,
  ) async {
    try {
      final companyRef = await FirestoreHelper.companyRef();
      final querySnapshot = await companyRef
          .collection('serviceOrders')
          .where('responsavelId', isEqualTo: technicianId)
          .where('status', isEqualTo: 'CONCLUIDA')
          .get();

      int totalCompleted = querySnapshot.docs.length;
      Map<String, int> categoriesCount = {};

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final String category = data['tipo'] ?? 'Geral';
        categoriesCount[category] = (categoriesCount[category] ?? 0) + 1;
      }

      final currentLevel = getLevel(totalCompleted);
      final nextThreshold = getNextLevelThreshold(totalCompleted);
      final progressToNext = nextThreshold > 0
          ? ((totalCompleted - (levelThresholds[currentLevel] ?? 0)) /
                    (nextThreshold - (levelThresholds[currentLevel] ?? 0)) *
                    100)
                .clamp(0, 100)
          : 100;

      List<Map<String, dynamic>> awardedBadges = [];

      if (totalCompleted >= 200) {
        awardedBadges.add({
          'name': 'Mestre FixIt',
          'icon': 'workspace_premium',
          'description': 'Completou mais de 200 ordens de serviço',
        });
      } else if (totalCompleted >= 100) {
        awardedBadges.add({
          'name': 'Expert',
          'icon': 'star',
          'description': 'Completou mais de 100 ordens de serviço',
        });
      } else if (totalCompleted >= 50) {
        awardedBadges.add({
          'name': 'Especialista',
          'icon': 'verified',
          'description': 'Completou mais de 50 ordens de serviço',
        });
      }

      categoriesCount.forEach((cat, count) {
        final threshold = categoryThresholds[cat] ?? 10;
        if (count >= threshold) {
          awardedBadges.add({
            'name': 'Especialista em $cat',
            'icon': 'build',
            'description': 'Completou $count ordens do tipo $cat',
          });
        }
      });

      return {
        'totalCompleted': totalCompleted,
        'currentLevel': currentLevel,
        'nextThreshold': nextThreshold,
        'progressToNext': progressToNext.round(),
        'categoriesCount': categoriesCount,
        'awardedBadges': awardedBadges,
      };
    } catch (e) {
      print('Error calculating expert score: $e');
      return {
        'totalCompleted': 0,
        'currentLevel': 'Novato',
        'nextThreshold': 10,
        'progressToNext': 0,
        'categoriesCount': <String, int>{},
        'awardedBadges': <Map<String, dynamic>>[],
      };
    }
  }
}
