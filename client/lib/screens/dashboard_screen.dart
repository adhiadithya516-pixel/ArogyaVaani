import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import '../providers/voice_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_card.dart';
import '../widgets/common/av_safety_disclaimer.dart';
import '../widgets/common/av_voice_button.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _handleVoiceCommand(
    BuildContext context,
    String text,
    String langCode,
    VoiceProvider voiceProvider,
  ) {
    final lower = text.toLowerCase();

    if (lower.contains('medicine') ||
        lower.contains('tablet') ||
        lower.contains('pill') ||
        lower.contains('\u0C94\u0CB7\u0CA7') ||
        lower.contains('\u0CAE\u0CBE\u0CA4\u0CCD\u0CB0\u0CC6')) {
      voiceProvider.speak(
        langCode == 'kn'
            ? '\u0C94\u0CB7\u0CA7\u0CBF \u0CAE\u0CBE\u0CB0\u0CCD\u0C97\u0CA6\u0CB0\u0CCD\u0CB6\u0CBF \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
            : 'Opening Medicine Guide',
        languageCode: langCode,
      );
      context.go('/medicine');
      return;
    }

    if (lower.contains('report') ||
        lower.contains('lab') ||
        lower.contains('test') ||
        lower.contains('\u0CB5\u0CB0\u0CA6') ||
        lower.contains('\u0CB2\u0CCD\u0CAF\u0CBE\u0CAC\u0CCD') ||
        lower.contains('\u0CAA\u0CB0\u0CC0\u0C95\u0CCD\u0CB7\u0CC6')) {
      voiceProvider.speak(
        langCode == 'kn'
            ? '\u0CB2\u0CCD\u0CAF\u0CBE\u0CAC\u0CCD \u0CB5\u0CB0\u0CA6\u0CBF\u0C97\u0CB3\u0CC1 \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
            : 'Opening Lab Reports',
        languageCode: langCode,
      );
      context.go('/reports');
      return;
    }

    if (lower.contains('symptom') ||
        lower.contains('pain') ||
        lower.contains('fever') ||
        lower.contains('\u0CB2\u0C95\u0CCD\u0CB7\u0CA3') ||
        lower.contains('\u0CA8\u0CCB\u0CB5\u0CC1') ||
        lower.contains('\u0C9C\u0CCD\u0CB5\u0CB0')) {
      voiceProvider.speak(
        langCode == 'kn'
            ? '\u0CB0\u0CCB\u0C97\u0CB2\u0C95\u0CCD\u0CB7\u0CA3 \u0CAA\u0CB0\u0CBF\u0CB6\u0CC0\u0CB2\u0CA8\u0CC6 \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
            : 'Opening Symptom Checker',
        languageCode: langCode,
      );
      context.go('/symptoms');
      return;
    }

    if (lower.contains('profile') ||
        lower.contains('\u0CAA\u0CCD\u0CB0\u0CCA\u0CAB\u0CC8\u0CB2\u0CCD')) {
      context.go('/profile');
    }
  }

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
    final l10n = AppLocalizations.of(context)!;
    final langCode = context.watch<LanguageProvider>().languageCode;
    final voiceProvider = context.watch<VoiceProvider>();

    return Scaffold(
      appBar: AvAppBar(title: l10n.appTitle),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AvCard(
                backgroundColor: AppTheme.primarySurface,
                borderColor: AppTheme.primaryColor,
                child: Column(
                  children: [
                    Text(
                      l10n.tapToSpeak,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    AvVoiceButton(
                      isListening: voiceProvider.isListening,
                      label: voiceProvider.isListening
                          ? l10n.listening
                          : l10n.tapToSpeak,
                      onPressed: () {
                        if (voiceProvider.isListening) {
                          voiceProvider.stopListening(
                            onFinalResult: (words) => _handleVoiceCommand(
                              context,
                              words,
                              langCode,
                              voiceProvider,
                            ),
                          );
                        } else {
                          voiceProvider.startListening(
                            languageCode: langCode,
                            onFinalResult: (words) => _handleVoiceCommand(
                              context,
                              words,
                              langCode,
                              voiceProvider,
                            ),
                          );
                        }
                      },
                    ),
                    if (voiceProvider.recognizedText.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        '"${voiceProvider.recognizedText}"',
                        style: const TextStyle(
                          fontSize: 18,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _QuickActionTile(
                icon: Icons.medication_rounded,
                title: l10n.medicineGuide,
                subtitle: l10n.medicineSubtitle,
                color: const Color(0xFF00796B),
                onSpeak: () => voiceProvider.speak(
                  '${l10n.medicineGuide}. ${l10n.medicineSubtitle}',
                  languageCode: langCode,
                ),
                onTap: () => context.go('/medicine'),
              ),
              const SizedBox(height: 14),
              _QuickActionTile(
                icon: Icons.description_rounded,
                title: l10n.labReports,
                subtitle: l10n.reportsSubtitle,
                color: const Color(0xFF0277BD),
                onSpeak: () => voiceProvider.speak(
                  '${l10n.labReports}. ${l10n.reportsSubtitle}',
                  languageCode: langCode,
                ),
                onTap: () => context.go('/reports'),
              ),
              const SizedBox(height: 14),
              _QuickActionTile(
                icon: Icons.healing_rounded,
                title: l10n.symptomChecker,
                subtitle: l10n.symptomsSubtitle,
                color: const Color(0xFFEF6C00),
                onSpeak: () => voiceProvider.speak(
                  '${l10n.symptomChecker}. ${l10n.symptomsSubtitle}',
                  languageCode: langCode,
                ),
                onTap: () => context.go('/symptoms'),
              ),
              const SizedBox(height: 20),
              const AvSafetyDisclaimer(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AvBottomNav(
        currentIndex: 0,
        onTap: (idx) => _onNavTap(context, idx),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onSpeak;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onSpeak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AvCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 34, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onSpeak,
            tooltip: 'Listen',
            icon: const Icon(
              Icons.volume_up_rounded,
              size: 30,
              color: AppTheme.primaryColor,
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 30,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }
}