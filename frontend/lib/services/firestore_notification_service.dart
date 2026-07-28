import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_helper.dart';
import 'local_notification_service.dart';

class FirestoreNotificationService {
  static StreamSubscription<QuerySnapshot>? _notificationSubscription;
  static StreamSubscription<QuerySnapshot>? _userNotificationSubscription;
  static FirebaseAuth _auth = FirebaseAuth.instance;
  static FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static void initializeForTest(FirebaseAuth auth, FirebaseFirestore firestore) {
    _auth = auth;
    _firestore = firestore;
  }

  static Future<CollectionReference?> _getCompanyNotificationsCollection() async {
    try {
      return await FirestoreHelper.companyCollection('notifications');
    } catch (_) {
      return null;
    }
  }

  /// Inicia a escuta em tempo real de notificações direcionadas ao usuário logado
  static void listenToUserNotifications() async {
    _notificationSubscription?.cancel();
    _userNotificationSubscription?.cancel();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    void handleSnapshot(QuerySnapshot snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data() as Map<String, dynamic>?;
          if (data != null) {
            final title = data['title'] as String? ?? 'Nova Notificação';
            final body = data['body'] as String? ?? '';
            LocalNotificationService.show(
              id: change.doc.id.hashCode,
              title: title,
              body: body,
            );
          }
        }
      }
    }

    // 1. Escuta notificações da empresa
    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        _notificationSubscription = compCol
            .where('userId', isEqualTo: user.uid)
            .where('read', isEqualTo: false)
            .snapshots()
            .listen(handleSnapshot, onError: (_) {});
      }
    } catch (_) {}

    // 2. Escuta notificações do próprio usuário (cross-company)
    _userNotificationSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .snapshots()
        .listen(handleSnapshot, onError: (_) {});
  }

  static void stopListening() {
    _notificationSubscription?.cancel();
    _notificationSubscription = null;
    _userNotificationSubscription?.cancel();
    _userNotificationSubscription = null;
  }

  static Future<void> sendNotification({
    required String targetUserId,
    required String title,
    required String body,
    String? orderId,
    String? type,
  }) async {
    if (targetUserId.isEmpty) return;

    final payload = {
      'userId': targetUserId,
      'senderId': _auth.currentUser?.uid,
      'title': title,
      'body': body,
      'read': false,
      if (orderId != null) 'orderId': orderId,
      if (type != null) 'type': type,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // 1. Salva em users/{targetUserId}/notifications (funciona para qualquer empresa)
    try {
      await _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('notifications')
          .doc()
          .set(payload);
    } catch (e) {
      print('Aviso: Não foi possível salvar em users/targetUserId/notifications ($e)');
    }

    // 2. Também tenta salvar na coleção da empresa do remetente
    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        await compCol.doc().set(payload);
      }
    } catch (_) {}

    final currentUser = _auth.currentUser;
    if (currentUser != null && currentUser.uid == targetUserId) {
      try {
        await LocalNotificationService.show(
          id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: title,
          body: body,
        );
      } catch (_) {}
    }
  }

  static Stream<int> streamUnreadCount() async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield 0;
      return;
    }

    final compCol = await _getCompanyNotificationsCollection();
    if (compCol != null) {
      yield* compCol
          .where('userId', isEqualTo: user.uid)
          .where('read', isEqualTo: false)
          .snapshots()
          .map((snapshot) => snapshot.docs.length);
      return;
    }

    yield* FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        final snapshot = await compCol
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .get();
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();
      }
    } catch (_) {}

    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }

  static Stream<List<Map<String, dynamic>>> streamNotifications() async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield [];
      return;
    }

    final compCol = await _getCompanyNotificationsCollection();
    if (compCol != null) {
      yield* compCol
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();
      });
      return;
    }

    yield* FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  static Future<void> markAsRead(String notificationId) async {
    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        await compCol.doc(notificationId).update({'read': true});
        return;
      }
    } catch (_) {}

    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(notificationId)
        .update({'read': true});
  }

  static Future<void> markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        final snapshot = await compCol
            .where('userId', isEqualTo: user.uid)
            .where('read', isEqualTo: false)
            .get();
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snapshot.docs) {
          batch.update(doc.reference, {'read': true});
        }
        await batch.commit();
        return;
      }
    } catch (_) {}

    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('read', isEqualTo: false)
        .get();

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  static Future<void> clearReadNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final compCol = await _getCompanyNotificationsCollection();
      if (compCol != null) {
        final snapshot = await compCol
            .where('userId', isEqualTo: user.uid)
            .where('read', isEqualTo: true)
            .get();
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        return;
      }
    } catch (_) {}

    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('read', isEqualTo: true)
        .get();

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
