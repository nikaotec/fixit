import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _usersCol => _firestore.collection('users');

  /// Fetches the profile of the currently logged-in user
  Future<UserProfileModel?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return getProfile(user.uid);
  }

  /// Fetches a profile by a specific UID
  Future<UserProfileModel?> getProfile(String uid) async {
    try {
      final doc = await _usersCol.doc(uid).get();
      if (!doc.exists) {
        return null;
      }
      return UserProfileModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    } catch (e) {
      print('Error fetching profile: $e');
      throw Exception('Falha ao carregar o perfil do usuário.');
    }
  }

  /// Creates a basic profile for a new user if it doesn't exist
  Future<UserProfileModel> createInitialProfile({
    required String uid,
    required String name,
    required String email,
  }) async {
    final existing = await getProfile(uid);
    if (existing != null) return existing;

    final newProfile = UserProfileModel(
      uid: uid,
      name: name,
      email: email,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _usersCol.doc(uid).set(newProfile.toMap());
    return newProfile;
  }

  /// Updates an existing user profile
  Future<void> updateProfile(UserProfileModel profile) async {
    try {
      final data = profile.toMap();
      data['updatedAt'] = DateTime.now().toIso8601String();
      await _usersCol.doc(profile.uid).update(data);
    } catch (e) {
      print('Error updating profile: $e');
      throw Exception('Falha ao atualizar os dados do perfil.');
    }
  }
}
