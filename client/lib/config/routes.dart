import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/dashboard_screen.dart';
import '../screens/login_screen.dart';
import '../screens/medicine_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/personal_information_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/profile_section_screen.dart';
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

GoRouter createAppRouter({
  required Stream<dynamic> authStateChanges,
  required bool Function() isAuthenticated,
}) => GoRouter(
  initialLocation: '/splash',

  refreshListenable: GoRouterRefreshStream(
    authStateChanges,
  ),

  // Protect private routes.
  redirect: (context, state) {
    final location = state.matchedLocation;
    final authenticated = isAuthenticated();

    final isPublicRoute = [
      '/splash',
      '/onboarding',
      '/login',
      '/register',
    ].contains(location);

    if (!authenticated && !isPublicRoute) {
      return '/onboarding';
    }

    if (authenticated &&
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
      builder: (context, state) => const MedicineScreen(),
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

    // Personal Information - Member 1
    GoRoute(
      path: '/profile/personal',
      builder: (context, state) => const PersonalInformationScreen(),
    ),

    // Health Information
    GoRoute(
      path: '/profile/health',
      builder:
          (context, state) => const ProfileSectionScreen(
            title: 'Health Information',
            description: 'View and manage your health profile.',
            icon: Icons.health_and_safety_outlined,
          ),
    ),

    // Emergency Contacts
    GoRoute(
      path: '/profile/emergency-contacts',
      builder:
          (context, state) => const ProfileSectionScreen(
            title: 'Emergency Contacts',
            description: 'Manage the people to contact during an emergency.',
            icon: Icons.contact_emergency_outlined,
          ),
    ),

    // Preferences
    GoRoute(
      path: '/profile/preferences',
      builder:
          (context, state) => const ProfileSectionScreen(
            title: 'Preferences',
            description: 'Manage your language and accessibility preferences.',
            icon: Icons.tune_outlined,
          ),
    ),

    // Security
    GoRoute(
      path: '/profile/security',
      builder:
          (context, state) => const ProfileSectionScreen(
            title: 'Security',
            description: 'Manage your account security.',
            icon: Icons.security_outlined,
          ),
    ),
  ],
);

final GoRouter appRouter = createAppRouter(
  authStateChanges: FirebaseAuth.instance.authStateChanges(),
  isAuthenticated: () => FirebaseAuth.instance.currentUser != null,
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
