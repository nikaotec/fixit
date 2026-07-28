import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/technician.dart';
import 'firestore_helper.dart';

class FirestoreTechnicianService {
  static FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static void initializeForTest(FirebaseFirestore firestore) {
    _firestore = firestore;
  }

  static FirebaseFirestore get _db => _firestore;

  static Future<List<Technician>> getAll() async {
    final companyId = await FirestoreHelper.getCompanyId();

    // 1. Busca técnicos da mesma empresa
    final snapshot = await _db
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .get();
    final companyTechs = snapshot.docs.map((doc) {
      return Technician.fromMap(doc.data(), doc.id);
    }).toList();

    // 2. Busca técnicos parceiros/favoritados pelo gestor/usuário
    final favTechs = await getFavoriteDetails();

    final Map<String, Technician> map = {};
    for (var t in companyTechs) {
      map[t.id] = t;
    }
    for (var t in favTechs) {
      map[t.id] = t;
    }

    return map.values.toList();
  }

  // Helper to match existing signature
  static Future<List<Technician>> search({required String query}) async {
    final q = query.toLowerCase().trim();

    // 1. Busca GLOBAL todos os usuários
    // Como a regra de segurança permite "if isAuth()", isso irá trazer todos os perfis públicos.
    final snapshot = await FirebaseFirestore.instance.collection('users').get();

    final allUsers = snapshot.docs
        .map((doc) => Technician.fromMap(doc.data(), doc.id))
        .toList();

    // 2. Filtro local global na lista com nome contendo >= 3 letras ou e-mail exato/contido
    final List<Technician> results = allUsers.where((t) {
      return t.name.toLowerCase().contains(q) ||
          (t.email?.toLowerCase().contains(q) ?? false);
    }).toList();

    return results;
  }

  static Future<Set<String>> getFavorites() async {
    final ids = await loadFavoriteIds();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data() ?? {};
          final firestoreFavs = (data['favoriteTechnicianUids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ?? [];
          ids.addAll(firestoreFavs);
        }
      } catch (_) {}
    }
    return ids;
  }

  static Future<List<Technician>> getFavoriteDetails() async {
    final ids = await getFavorites();
    if (ids.isEmpty) return [];

    // Precisamos buscar globalmente para que os favoritos de fora da empresa também apareçam nos ComboBoxes
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    final all = snapshot.docs
        .map((doc) => Technician.fromMap(doc.data(), doc.id))
        .toList();

    return all.where((t) => ids.contains(t.id)).toList();
  }

  static Future<Set<String>> setFavorite({
    required String technicianId,
    required bool isFavorite,
  }) async {
    final ids = await loadFavoriteIds();
    if (isFavorite) {
      ids.add(technicianId);
    } else {
      ids.remove(technicianId);
    }
    await saveFavoriteIds(ids);

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'favoriteTechnicianUids': ids.toList(),
        }, SetOptions(merge: true));
      } catch (e) {
        print('Erro ao sincronizar favoritos no Firestore: $e');
      }
    }

    return ids;
  }

  // --- Local Cache Helpers (copied/adapted from legacy Service to keep behavior) ---

  // Chave unificada com UserProvider para favoritos
  static const _favoritesKey = 'favoriteTechnicianUids';
  static const _favoritesCacheKey = 'favorite_technicians_cache';

  static Future<List<Technician>> loadCachedFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_favoritesCacheKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> data = jsonDecode(raw);
      return data
          .whereType<Map<String, dynamic>>() // Ensure correct type
          .map((e) => Technician.fromMap(e, e['id'] ?? ''))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveCachedFavorites(List<Technician> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = favorites.map((t) => t.toMap()).toList();
    await prefs.setString(_favoritesCacheKey, jsonEncode(payload));
  }

  static Future<Set<String>> loadFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_favoritesKey) ?? [];
    return list.toSet();
  }

  static Future<void> saveFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, ids.toList());
  }

  static Future<void> submitReview({
    required String technicianId,
    required double rating,
    String? comment,
  }) async {
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(technicianId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final doc = await transaction.get(userRef);
      if (!doc.exists) throw Exception('Technician not found');

      final data = doc.data() as Map<String, dynamic>;
      final currentRating = (data['rating'] as num?)?.toDouble() ?? 0.0;
      final currentCount = (data['reviewCount'] as num?)?.toInt() ?? 0;

      final newCount = currentCount + 1;
      final newRating = ((currentRating * currentCount) + rating) / newCount;

      transaction.update(userRef, {
        'rating': newRating,
        'reviewCount': newCount,
      });

      // Add review to subcollection
      final reviewRef = userRef.collection('reviews').doc();
      transaction.set(reviewRef, {
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> awardExecutionXP(
    String technicianId,
    bool isOnTime,
  ) async {
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(technicianId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final doc = await transaction.get(userRef);
      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;
      int currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      List<String> currentBadges = List<String>.from(data['badges'] ?? []);
      int onTimeExecutions = (data['onTimeExecutions'] as num?)?.toInt() ?? 0;
      int completed = (data['completed'] as num?)?.toInt() ?? 0;

      // Logic: 50 XP for completion, extra 50 XP if on time
      int earnedXp = 50;
      if (isOnTime) {
        earnedXp += 50;
        onTimeExecutions++;
      }

      currentXp += earnedXp;
      completed++;

      // Level calculation: Each level requires 1000 * level XP
      // This is a simple progression, e.g., Level 2 needs 1000 XP, Level 3 needs 3000 XP total.
      // Easiest is just dividing and seeing if it levels up. Let's do Level = (XP / 500) + 1
      int newLevel = (currentXp / 500).floor() + 1;

      // Badges
      if (onTimeExecutions >= 10 &&
          !currentBadges.contains('first_10_ontime')) {
        currentBadges.add('first_10_ontime');
      }
      if (completed >= 50 && !currentBadges.contains('50_completed')) {
        currentBadges.add('50_completed');
      }
      if (newLevel >= 5 && !currentBadges.contains('level_5_veteran')) {
        currentBadges.add('level_5_veteran');
      }

      transaction.update(userRef, {
        'xp': currentXp,
        'level': newLevel,
        'badges': currentBadges,
        'onTimeExecutions': onTimeExecutions,
        'completed': completed,
      });
    });
  }

  static Future<void> updateTechnicianXp({
    required String technicianId,
    required int deltaXp,
    required String reason,
    String? orderId,
  }) async {
    final userRef = _db
        .collection('users')
        .doc(technicianId);

    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(userRef);
      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;
      int currentXp = (data['xp'] as num?)?.toInt() ?? 0;
      int newXp = (currentXp + deltaXp).clamp(0, 999999);
      int newLevel = (newXp / 500).floor() + 1;

      transaction.update(userRef, {
        'xp': newXp,
        'level': newLevel,
      });

      final historyRef = userRef.collection('xpHistory').doc();
      transaction.set(historyRef, {
        'deltaXp': deltaXp,
        'newXp': newXp,
        'reason': reason,
        if (orderId != null) 'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
