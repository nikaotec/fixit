import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class GoogleAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _googleSignIn.initialize(
      serverClientId:
          '39134475239-bido0j15qnjppu5o4hidtibe9skp90jh.apps.googleusercontent.com',
    );
    _initialized = true;
  }

  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      debugPrint('🔵 Starting Google Sign-In flow...');

      await _ensureInitialized();

      final GoogleSignInAccount? googleUser = await _googleSignIn
          .authenticate();

      if (googleUser == null) {
        debugPrint('⚠️ Google Sign-In canceled by user');
        return {'success': false, 'message': 'Sign-in canceled by user'};
      }

      debugPrint('✅ Google account selected: ${googleUser.email}');

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      debugPrint('✅ Google authentication obtained');

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      debugPrint('✅ Firebase credential created');

      final UserCredential userCredential = await _firebaseAuth
          .signInWithCredential(credential);

      debugPrint('✅ Firebase authentication successful');

      final String? idToken = await userCredential.user?.getIdToken();

      debugPrint('✅ Firebase ID token obtained');

      return {
        'success': true,
        'user': userCredential,
        'idToken': idToken,
        'email': userCredential.user?.email,
        'displayName': userCredential.user?.displayName,
        'photoUrl': userCredential.user?.photoURL,
      };
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ Firebase Auth Exception: ${e.code} - ${e.message}');
      String message;
      switch (e.code) {
        case 'account-exists-with-different-credential':
          message =
              'An account already exists with the same email address but different sign-in credentials.';
          break;
        case 'invalid-credential':
          message = 'The credential is malformed or has expired.';
          break;
        case 'operation-not-allowed':
          message = 'Google sign-in is not enabled. Please contact support.';
          break;
        case 'user-disabled':
          message = 'This user account has been disabled.';
          break;
        case 'user-not-found':
          message = 'No user found with this credential.';
          break;
        case 'wrong-password':
          message = 'Wrong password provided.';
          break;
        case 'invalid-verification-code':
          message = 'The verification code is invalid.';
          break;
        case 'invalid-verification-id':
          message = 'The verification ID is invalid.';
          break;
        default:
          message = 'Authentication failed: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      debugPrint('❌ Unexpected error during Google Sign-In: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred: ${e.toString()}',
      };
    }
  }

  Future<void> signOut() async {
    await Future.wait([_firebaseAuth.signOut(), _googleSignIn.signOut()]);
  }

  bool get isSignedIn => _firebaseAuth.currentUser != null;

  User? get currentUser => _firebaseAuth.currentUser;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();
}
