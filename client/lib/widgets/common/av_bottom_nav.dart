import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../l10n/app_localizations.dart';

class AvBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const AvBottomNav({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return NavigationBar(
      height: 76,
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      backgroundColor: AppTheme.surface,
      indicatorColor: AppTheme.primarySurface,
      destinations: [
        NavigationDestination(icon: const Icon(Icons.home_outlined, size: 28), selectedIcon: const Icon(Icons.home_rounded, size: 30, color: AppTheme.primaryColor), label: l10n.navHome),
        NavigationDestination(icon: const Icon(Icons.description_outlined, size: 28), selectedIcon: const Icon(Icons.description_rounded, size: 30, color: AppTheme.primaryColor), label: l10n.navReports),
        NavigationDestination(icon: const Icon(Icons.medication_outlined, size: 28), selectedIcon: const Icon(Icons.medication_rounded, size: 30, color: AppTheme.primaryColor), label: l10n.navMedicine),
        NavigationDestination(icon: const Icon(Icons.healing_outlined, size: 28), selectedIcon: const Icon(Icons.healing_rounded, size: 30, color: AppTheme.primaryColor), label: l10n.navSymptoms),
        NavigationDestination(icon: const Icon(Icons.person_outline_rounded, size: 28), selectedIcon: const Icon(Icons.person_rounded, size: 30, color: AppTheme.primaryColor), label: l10n.navProfile),
      ],
    );
  }
}
