import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/splash_screen.dart';

import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_safety_disclaimer.dart';

// Monitors Firebase authentication changes and refreshes GoRouter.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',

  // Refresh routing whenever Firebase authentication changes.
  refreshListenable: GoRouterRefreshStream(
    FirebaseAuth.instance.authStateChanges(),
  ),

  // Protect private routes.
  redirect: (context, state) {
    final location = state.matchedLocation;

    // Read authentication directly from Firebase.
    final isAuthenticated = FirebaseAuth.instance.currentUser != null;

    // Routes accessible without login.
    final isPublicRoute = [
      '/splash',
      '/onboarding',
      '/login',
      '/register',
    ].contains(location);

    // Redirect unauthenticated users away from private screens.
    if (!isAuthenticated && !isPublicRoute) {
      return '/onboarding';
    }

    // Prevent authenticated users from returning to login screens.
    if (isAuthenticated &&
        (location == '/onboarding' ||
            location == '/login' ||
            location == '/register')) {
      return '/dashboard';
    }

    return null;
  },

  routes: [
    // Splash Screen
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),

    // Onboarding Screen
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),

    // Login Screen
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

    // Registration Screen
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),

    // Dashboard
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),

    // Medical Reports
    GoRoute(
      path: '/reports',
      builder:
          (context, state) => const _ModulePlaceholderScreen(
            title: 'Lab Reports',
            tabIndex: 1,
            description: 'Member 4 Reports module will mount here.',
          ),
    ),

    // Medicine Identification
    GoRoute(
      path: '/medicine',
      builder:
          (context, state) => const _ModulePlaceholderScreen(
            title: 'Medicine Guide',
            tabIndex: 2,
            description:
                'Member 3 Smart Medicine Identification module will mount here.',
          ),
    ),

    // Symptom Checker
    GoRoute(
      path: '/symptoms',
      builder:
          (context, state) => const _ModulePlaceholderScreen(
            title: 'Symptom Checker',
            tabIndex: 3,
            description: 'Symptoms guidance module will mount here.',
          ),
    ),

    // User Profile - Member 1
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
  ],
);

// Placeholder screen for modules not yet integrated.
class _ModulePlaceholderScreen extends StatelessWidget {
  final String title;
  final int tabIndex;
  final String description;

  const _ModulePlaceholderScreen({
    required this.title,
    required this.tabIndex,
    required this.description,
  });

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;

      case 1:
        context.go('/reports');
        break;

      case 2:
        context.go('/medicine');
        break;

      case 3:
        context.go('/symptoms');
        break;

      case 4:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AvAppBar(title: title),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              description,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const AvSafetyDisclaimer(),
          ],
        ),
      ),
      bottomNavigationBar: AvBottomNav(
        currentIndex: tabIndex,
        onTap: (index) => _onNavTap(context, index),
      ),
    );
  }
}
