import 'package:firebase_auth/firebase_auth.dart';

import 'api_service.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Current authenticated user
  User? get currentUser => _auth.currentUser;

  // Firebase authentication state
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register through the Express backend
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await ApiService.instance.publicPost(
        '/auth/register',
        body: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      );

      // Backend creates the Firebase Auth account and Firestore profile.
      // Now authenticate the newly registered user on the Flutter client.
      await login(
        email: email,
        password: password,
      );

      return response;
    } catch (e) {
      throw Exception(_cleanError(e));
    }
  }

  // Login using Firebase Authentication
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Unable to log out. Please try again.');
    }
  }

  // Send password reset email
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthError(e));
    }
  }

  // Retrieve Firebase ID token
  Future<String?> getIdToken() async {
    try {
      return await _auth.currentUser?.getIdToken();
    } catch (e) {
      throw Exception('Unable to retrieve authentication token.');
    }
  }

  // Check whether a user is authenticated
  bool get isAuthenticated => _auth.currentUser != null;

  // Clean exception messages
  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // Firebase error handling
  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email address.';

      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';

      case 'email-already-in-use':
        return 'An account already exists with this email.';

      case 'weak-password':
        return 'Please choose a stronger password.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      default:
        return e.message ?? 'Authentication failed.';
    }
  }
}