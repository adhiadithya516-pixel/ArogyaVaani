import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<User?>? _authSubscription;

  AuthProvider() {
    _user = _authService.currentUser;

    _authSubscription = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  // Getters.
  User? get user => _user;

  bool get isAuthenticated => _user != null;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  // Register a new user.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _performAuthOperation(() async {
      await _authService.register(name: name, email: email, password: password);
    });
  }

  // Log in an existing user.
  Future<bool> login({required String email, required String password}) async {
    return _performAuthOperation(() async {
      await _authService.login(email: email, password: password);
    });
  }

  // Common authentication operation handler.
  Future<bool> _performAuthOperation(Future<void> Function() operation) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();

      _user = _authService.currentUser;

      return true;
    } on FirebaseAuthException catch (error) {
      _errorMessage = error.message ?? 'Authentication failed.';
      return false;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get Firebase ID token.
  Future<String?> getIdToken() async {
    return _authService.getIdToken();
  }

  // Retrieve authenticated user's profile.
  Future<Map<String, dynamic>> getProfile() async {
    return _authService.getProfile();
  }

  // Update authenticated user's profile.
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> updates,
  ) async {
    final response = await _authService.updateProfile(updates);

    notifyListeners();

    return response;
  }

  // Log out current user.
  Future<void> logout() async {
    await _authService.logout();

    _user = null;

    notifyListeners();
  }

  // Clean up authentication listener.
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
