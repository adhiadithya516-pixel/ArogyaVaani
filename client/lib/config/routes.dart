import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/dashboard_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/splash_screen.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_safety_disclaimer.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
    GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
    GoRoute(
      path: '/reports',
      builder: (context, state) => const _ModulePlaceholderScreen(
        title: 'Lab Reports',
        tabIndex: 1,
        description: 'Member 4 Reports module will mount here.',
      ),
    ),
    GoRoute(
      path: '/medicine',
      builder: (context, state) => const _ModulePlaceholderScreen(
        title: 'Medicine Guide',
        tabIndex: 2,
        description: 'Member 3 Smart Medicine Identification module will mount here.',
      ),
    ),
    GoRoute(
      path: '/symptoms',
      builder: (context, state) => const _ModulePlaceholderScreen(
        title: 'Symptom Checker',
        tabIndex: 3,
        description: 'Symptoms guidance module will mount here.',
      ),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const _ModulePlaceholderScreen(
        title: 'Health Profile',
        tabIndex: 4,
        description: 'Member 1 Profile & Auth module will mount here.',
      ),
    ),
  ],
);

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
      case 0: context.go('/dashboard'); break;
      case 1: context.go('/reports'); break;
      case 2: context.go('/medicine'); break;
      case 3: context.go('/symptoms'); break;
      case 4: context.go('/profile'); break;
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
            Text(description, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            const AvSafetyDisclaimer(),
          ],
        ),
      ),
      bottomNavigationBar: AvBottomNav(currentIndex: tabIndex, onTap: (idx) => _onNavTap(context, idx)),
    );
  }
}
