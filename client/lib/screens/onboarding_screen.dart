import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import '../providers/voice_provider.dart';
import '../widgets/common/av_button.dart';
import '../widgets/common/av_card.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final langProvider = context.watch<LanguageProvider>();
    final voiceProvider = context.read<VoiceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePaddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.record_voice_over_rounded,
                size: 64,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.welcomeTitle,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.welcomeSubtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Text(
                'Choose Language / \u0CAD\u0CBE\u0CB7\u0CC6 / \u092D\u093E\u0937\u093E',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              AvCard(
                onTap: () {
                  langProvider.setLanguage('kn');
                  voiceProvider.speak(
                    '\u0C95\u0CA8\u0CCD\u0CA8\u0CA1 \u0CAD\u0CBE\u0CB7\u0CC6\u0CAF\u0CA8\u0CCD\u0CA8\u0CC1 \u0C86\u0CAF\u0CCD\u0C95\u0CC6 \u0CAE\u0CBE\u0CA1\u0CB2\u0CBE\u0C97\u0CBF\u0CA6\u0CC6',
                    languageCode: 'kn',
                  );
                },
                backgroundColor: langProvider.isKannada
                    ? AppTheme.primarySurface
                    : AppTheme.surface,
                borderColor: langProvider.isKannada
                    ? AppTheme.primaryColor
                    : Colors.grey.shade300,
                child: Row(
                  children: [
                    Icon(
                      langProvider.isKannada
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: AppTheme.primaryColor,
                      size: 30,
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        '\u0C95\u0CA8\u0CCD\u0CA8\u0CA1 (Kannada)',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AvCard(
                onTap: () {
                  langProvider.setLanguage('hi');
                  voiceProvider.speak(
                    '\u0939\u093F\u0928\u094D\u0926\u0940 \u092D\u093E\u0937\u093E \u091A\u0941\u0928\u0940 \u0917\u0908 \u0939\u0948',
                    languageCode: 'hi',
                  );
                },
                backgroundColor: langProvider.isHindi
                    ? AppTheme.primarySurface
                    : AppTheme.surface,
                borderColor: langProvider.isHindi
                    ? AppTheme.primaryColor
                    : Colors.grey.shade300,
                child: Row(
                  children: [
                    Icon(
                      langProvider.isHindi
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: AppTheme.primaryColor,
                      size: 30,
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        '\u0939\u093F\u0928\u094D\u0926\u0940 (Hindi)',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AvCard(
                onTap: () {
                  langProvider.setLanguage('en');
                  voiceProvider.speak(
                    'English language selected',
                    languageCode: 'en',
                  );
                },
                backgroundColor: langProvider.isEnglish
                    ? AppTheme.primarySurface
                    : AppTheme.surface,
                borderColor: langProvider.isEnglish
                    ? AppTheme.primaryColor
                    : Colors.grey.shade300,
                child: Row(
                  children: [
                    Icon(
                      langProvider.isEnglish
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: AppTheme.primaryColor,
                      size: 30,
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'English',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const AvSafetyDisclaimer(),
              const SizedBox(height: 24),
              AvButton(
                label: l10n.getStarted,
                icon: Icons.arrow_forward_rounded,
                onPressed: () => context.go('/dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}