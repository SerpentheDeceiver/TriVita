import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Web OAuth Client ID from Firebase Console (trivita-31e00)
  static const String _webGoogleClientId = 
      '456929391767-n25o5n5sm9lbii5ibidu1hk2qskaf7h5.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = kIsWeb
      ? GoogleSignIn(clientId: _webGoogleClientId)
      : GoogleSignIn();

  User? getCurrentUser() => _auth.currentUser;

  // Email/Password Registration
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      await userCredential.user?.updateDisplayName(name);
      
      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] FirebaseAuthException during registration:');
      print('   Code: ${e.code}');
      print('   Message: ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('❌ [AUTH] Unexpected error during registration: $e');
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  // Email/Password Sign In
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result;
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] FirebaseAuthException during sign-in:');
      print('   Code: ${e.code}');
      print('   Message: ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('❌ [AUTH] Unexpected error during sign-in: $e');
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  // Google Sign In
  Future<UserCredential> signInWithGoogle() async {
    try {
      // Trigger the Google Authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) throw 'Google sign-in cancelled.';

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      final result = await _auth.signInWithCredential(credential);
      return result;
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] FirebaseAuthException during Google sign-in:');
      print('   Code: ${e.code}');
      print('   Message: ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('❌ [AUTH] Unexpected error during Google sign-in: $e');
      throw 'Google sign-in failed. Please try again.';
    }
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      throw 'Sign out failed. Please try again.';
    }
  }

  // Handle Firebase Auth Exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password is too weak.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
