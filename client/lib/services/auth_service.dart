import 'package:firebase_auth/firebase_auth.dart';
import 'api_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ApiService _apiService = ApiService();

  // Get currently authenticated Firebase user.
  User? get currentUser => _auth.currentUser;

  // Listen to Firebase authentication changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register through backend, then establish Firebase client session.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _apiService.postPublic('/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });

    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Existing users sign in directly through Firebase.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Get Firebase ID token for authenticated API requests.
  Future<String?> getIdToken() async {
    return await _auth.currentUser?.getIdToken();
  }

  // Log out the current Firebase user.
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Retrieve authenticated user's profile from backend.
  Future<Map<String, dynamic>> getProfile() async {
    return _apiService.get('/auth/profile');
  }

  // Update authenticated user's profile through backend.
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> updates,
  ) async {
    return _apiService.put('/auth/profile', updates);
  }
}
