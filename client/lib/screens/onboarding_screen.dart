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
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 28),

              const Text(
                'Choose Your Language / ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Kannada language selection
              AvCard(
                onTap: () {
                  langProvider.setLanguage('kn');

                  voiceProvider.speak(
                    'ಕನ್ನಡ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ',
                    languageCode: 'kn',
                  );
                },
                backgroundColor:
                    langProvider.isKannada
                        ? AppTheme.primarySurface
                        : AppTheme.surface,
                borderColor:
                    langProvider.isKannada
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
                        'ಕನ್ನಡ (Kannada)',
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

              const SizedBox(height: 14),

              // English language selection
              AvCard(
                onTap: () {
                  langProvider.setLanguage('en');

                  voiceProvider.speak(
                    'English language selected',
                    languageCode: 'en',
                  );
                },
                backgroundColor:
                    !langProvider.isKannada
                        ? AppTheme.primarySurface
                        : AppTheme.surface,
                borderColor:
                    !langProvider.isKannada
                        ? AppTheme.primaryColor
                        : Colors.grey.shade300,
                child: Row(
                  children: [
                    Icon(
                      !langProvider.isKannada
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

              const SizedBox(height: 24),

              const AvSafetyDisclaimer(),

              const SizedBox(height: 28),

              // Continue to login
              AvButton(
                label: l10n.getStarted,
                icon: Icons.arrow_forward_rounded,
                onPressed: () {
                  context.go('/login');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
