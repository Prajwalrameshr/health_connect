import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream of user state changes (sign in, sign out)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Get the current user
  User? get currentUser => _auth.currentUser;

  /// Sign in with email and password
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthService: Failed to sign in. Error code: ${e.code}');
      // Handle specific error codes here if needed
      rethrow;
    } catch (e) {
      debugPrint('FirebaseAuthService: Unknown error during sign in: $e');
      rethrow;
    }
  }

  /// Sign up with email and password
  Future<User?> signUpWithEmailAndPassword(String email, String password) async {
    try {
      final UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthService: Failed to sign up. Error code: ${e.code}');
      rethrow;
    } catch (e) {
      debugPrint('FirebaseAuthService: Unknown error during sign up: $e');
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('FirebaseAuthService: Failed to sign out: $e');
    }
  }
}
