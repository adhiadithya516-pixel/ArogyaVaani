import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/voice_provider.dart';

class AvSafetyDisclaimer extends StatelessWidget {
  const AvSafetyDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final langCode = context.watch<LanguageProvider>().languageCode;
    final voiceProvider = context.watch<VoiceProvider>();

    return InkWell(
      onTap: () {
        if (voiceProvider.isSpeaking) {
          voiceProvider.stopSpeaking();
        } else {
          voiceProvider.speak(l10n.safetyDisclaimer, languageCode: langCode);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.warningColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppTheme.warningColor,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.safetyDisclaimer,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              voiceProvider.isSpeaking
                  ? Icons.stop_circle_rounded
                  : Icons.volume_up_rounded,
              color: AppTheme.primaryColor,
              size: 30,
            ),
          ],
        ),
      ),
    );
  }
}