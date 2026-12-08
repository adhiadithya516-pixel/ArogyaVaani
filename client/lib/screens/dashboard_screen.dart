import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import '../providers/voice_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_button.dart';
import '../widgets/common/av_card.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptVoiceNavigationOnEntry();
    });
  }

  String _promptTitle(String langCode) {
    if (langCode == 'kn') {
      return '\u0CA8\u0CBF\u0CAE\u0C97\u0CC6 \u0CA7\u0CCD\u0CB5\u0CA8\u0CBF \u0CA8\u0CCD\u0CAF\u0CBE\u0CB5\u0CBF\u0C97\u0CC7\u0CB6\u0CA8\u0CCD \u0CAC\u0CC7\u0C95\u0CC7?';
    }
    if (langCode == 'hi') {
      return '\u0915\u094D\u092F\u093E \u0906\u092A\u0915\u094B \u0935\u0949\u092F\u0938 \u0928\u0947\u0935\u093F\u0917\u0947\u0936\u0928 \u091A\u093E\u0939\u093F\u090F?';
    }
    return 'Do you want voice navigation?';
  }

  String _promptBody(String langCode) {
    if (langCode == 'kn') {
      return '\u0C94\u0CB7\u0CA7\u0CBF, \u0CB2\u0CCD\u0CAF\u0CBE\u0CAC\u0CCD \u0CB5\u0CB0\u0CA6\u0CBF, \u0C85\u0CA5\u0CB5\u0CBE \u0CB0\u0CCB\u0C97\u0CB2\u0C95\u0CCD\u0CB7\u0CA3 \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CB2\u0CC1 \u0CA8\u0CC0\u0CB5\u0CC1 \u0CAE\u0CBE\u0CA4\u0CA8\u0CBE\u0CA1\u0CAC\u0CB9\u0CC1\u0CA6\u0CC1.';
    }
    if (langCode == 'hi') {
      return '\u0926\u0935\u093E, \u0932\u0948\u092C \u0930\u093F\u092A\u094B\u0930\u094D\u091F, \u092F\u093E \u0932\u0915\u094D\u0937\u0923 \u0916\u094B\u0932\u0928\u0947 \u0915\u0947 \u0932\u093F\u090F \u0906\u092A \u092C\u094B\u0932 \u0938\u0915\u0924\u0947 \u0939\u0948\u0902\u0964';
    }
    return 'You can speak to open Medicine Guide, Lab Reports, or Symptom Checker hands-free.';
  }

  String _yesLabel(String langCode) {
    if (langCode == 'kn') return '\u0CB9\u0CCC\u0CA6\u0CC1, \u0CA7\u0CCD\u0CB5\u0CA8\u0CBF \u0C86\u0CA8\u0CCD \u0CAE\u0CBE\u0CA1\u0CBF';
    if (langCode == 'hi') return '\u0939\u093E\u0901, \u0935\u0949\u092F\u0938 \u091A\u093E\u0932\u0942 \u0915\u0930\u0947\u0902';
    return 'Yes, Enable Voice';
  }

  String _noLabel(String langCode) {
    if (langCode == 'kn') return '\u0CAC\u0CC7\u0CA1, \u0C9F\u0C9A\u0CCD \u0CAC\u0CB3\u0CB8\u0CBF';
    if (langCode == 'hi') return '\u0928\u0939\u0940\u0902, \u091F\u091A \u0915\u093E \u0909\u092A\u092F\u094B\u0917 \u0915\u0930\u0947\u0902';
    return 'No, Use Touch';
  }

  Future<void> _promptVoiceNavigationOnEntry() async {
    final voiceProvider = context.read<VoiceProvider>();
    final langCode = context.read<LanguageProvider>().languageCode;

    if (voiceProvider.hasPromptedOnEntry) {
      if (voiceProvider.voiceNavEnabled) {
        _beginAutoListening(langCode, voiceProvider);
      }
      return;
    }

    voiceProvider.markPromptedOnEntry();
    final title = _promptTitle(langCode);
    final body = _promptBody(langCode);

    voiceProvider.speak('$title $body', languageCode: langCode);

    if (!mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        ),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.primarySurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.record_voice_over_rounded,
                size: 48,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Text(
          body,
          style: const TextStyle(
            fontSize: 18,
            color: AppTheme.textSecondary,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AvButton(
                label: _yesLabel(langCode),
                icon: Icons.mic_rounded,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                  ),
                ),
                child: Text(
                  _noLabel(langCode),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!mounted) return;
    await voiceProvider.stopSpeaking();

    if (accepted == true) {
      voiceProvider.setVoiceNavEnabled(true);
      _beginAutoListening(langCode, voiceProvider);
    } else {
      voiceProvider.setVoiceNavEnabled(false);
    }
  }

  void _beginAutoListening(String langCode, VoiceProvider voiceProvider) {
    if (voiceProvider.isListening) return;
    voiceProvider.startListening(
      languageCode: langCode,
      onFinalResult: (words) =>
          _handleVoiceCommand(context, words, langCode, voiceProvider),
    );
  }

  void _handleVoiceCommand(
    BuildContext context,
    String text,
    String langCode,
    VoiceProvider voiceProvider,
  ) {
    final lower = text.toLowerCase();

    // Medicine: English + Kannada (ಔಷಧ, ಮಾತ್ರೆ) + Hindi (दवा, गोली)
    if (lower.contains('medicine') ||
        lower.contains('tablet') ||
        lower.contains('pill') ||
        lower.contains('\u0C94\u0CB7\u0CA7') ||
        lower.contains('\u0CAE\u0CBE\u0CA4\u0CCD\u0CB0\u0CC6') ||
        lower.contains('\u0926\u0935\u093E') ||
        lower.contains('\u0917\u094B\u0932\u0940')) {
      final msg = langCode == 'kn'
          ? '\u0C94\u0CB7\u0CA7\u0CBF \u0CAE\u0CBE\u0CB0\u0CCD\u0C97\u0CA6\u0CB0\u0CCD\u0CB6\u0CBF \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
          : langCode == 'hi'
              ? '\u0926\u0935\u093E \u0917\u093E\u0907\u0921 \u0916\u0941\u0932 \u0930\u0939\u093E \u0939\u0948'
              : 'Opening Medicine Guide';
      voiceProvider.speak(msg, languageCode: langCode);
      context.go('/medicine');
      return;
    }

    // Lab Reports: English + Kannada (ವರದ, ಲ್ಯಾಬ್) + Hindi (रिपोर्ट, जांच, लैब)
    if (lower.contains('report') ||
        lower.contains('lab') ||
        lower.contains('test') ||
        lower.contains('\u0CB5\u0CB0\u0CA6') ||
        lower.contains('\u0CB2\u0CCD\u0CAF\u0CBE\u0CAC\u0CCD') ||
        lower.contains('\u0CAA\u0CB0\u0CC0\u0C95\u0CCD\u0CB7\u0CC6') ||
        lower.contains('\u0930\u093F\u092A\u094B\u0930\u094D\u091F') ||
        lower.contains('\u091C\u093E\u0902\u091A') ||
        lower.contains('\u0932\u0948\u092C')) {
      final msg = langCode == 'kn'
          ? '\u0CB2\u0CCD\u0CAF\u0CBE\u0CAC\u0CCD \u0CB5\u0CB0\u0CA6\u0CBF\u0C97\u0CB3\u0CC1 \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
          : langCode == 'hi'
              ? '\u0932\u0948\u092C \u0930\u093F\u092A\u094B\u0930\u094D\u091F \u0916\u0941\u0932 \u0930\u0939\u0940 \u0939\u0948'
              : 'Opening Lab Reports';
      voiceProvider.speak(msg, languageCode: langCode);
      context.go('/reports');
      return;
    }

    // Symptoms: English + Kannada (ಲಕ್ಷಣ, ನೋವು, ಜ್ವರ) + Hindi (लक्षण, दर्द, बुखार)
    if (lower.contains('symptom') ||
        lower.contains('pain') ||
        lower.contains('fever') ||
        lower.contains('\u0CB2\u0C95\u0CCD\u0CB7\u0CA3') ||
        lower.contains('\u0CA8\u0CCB\u0CB5\u0CC1') ||
        lower.contains('\u0C9C\u0CCD\u0CB5\u0CB0') ||
        lower.contains('\u0932\u0915\u094D\u0937\u0923') ||
        lower.contains('\u0926\u0930\u094D\u0926') ||
        lower.contains('\u092C\u0941\u0916\u093E\u0930')) {
      final msg = langCode == 'kn'
          ? '\u0CB0\u0CCB\u0C97\u0CB2\u0C95\u0CCD\u0CB7\u0CA3 \u0CAA\u0CB0\u0CBF\u0CB6\u0CC0\u0CB2\u0CA8\u0CC6 \u0CA4\u0CC6\u0CB0\u0CC6\u0CAF\u0CC1\u0CA4\u0CCD\u0CA4\u0CBF\u0CA6\u0CC6'
          : langCode == 'hi'
              ? '\u0932\u0915\u094D\u0937\u0923 \u091C\u093E\u0902\u091A \u0916\u0941\u0932 \u0930\u0939\u0940 \u0939\u0948'
              : 'Opening Symptom Checker';
      voiceProvider.speak(msg, languageCode: langCode);
      context.go('/symptoms');
      return;
    }

    // Profile: English + Kannada (ಪ್ರೊಫೈಲ್) + Hindi (प्रोफाइल)
    if (lower.contains('profile') ||
        lower.contains('\u0CAA\u0CCD\u0CB0\u0CCA\u0CAB\u0CC8\u0CB2\u0CCD') ||
        lower.contains('\u092A\u094D\u0930\u094B\u092B\u093E\u0907\u0932')) {
      context.go('/profile');
      return;
    }

    // Resume listening automatically if voice navigation is active and no route matched
    if (voiceProvider.voiceNavEnabled && mounted) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted && voiceProvider.voiceNavEnabled) {
          _beginAutoListening(langCode, voiceProvider);
        }
      });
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
                backgroundColor: voiceProvider.voiceNavEnabled
                    ? AppTheme.primarySurface
                    : AppTheme.surface,
                borderColor: voiceProvider.voiceNavEnabled
                    ? AppTheme.primaryColor
                    : Colors.grey.shade300,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      voiceProvider.isListening
                          ? Icons.mic_rounded
                          : Icons.mic_off_rounded,
                      size: 30,
                      color: voiceProvider.voiceNavEnabled
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            voiceProvider.voiceNavEnabled
                                ? (voiceProvider.isListening
                                    ? l10n.listening
                                    : (langCode == 'kn'
                                        ? '\u0CA7\u0CCD\u0CB5\u0CA8\u0CBF \u0CA8\u0CCD\u0CAF\u0CBE\u0CB5\u0CBF\u0C97\u0CC7\u0CB6\u0CA8\u0CCD \u0C86\u0CA8\u0CCD'
                                        : langCode == 'hi'
                                            ? '\u0935\u0949\u092F\u0938 \u0928\u0947\u0935\u093F\u0917\u0947\u0936\u0928 \u091A\u093E\u0932\u0942 \u0939\u0948'
                                            : 'Voice Navigation Active'))
                                : (langCode == 'kn'
                                    ? '\u0CA7\u0CCD\u0CB5\u0CA8\u0CBF \u0CA8\u0CCD\u0CAF\u0CBE\u0CB5\u0CBF\u0C97\u0CC7\u0CB6\u0CA8\u0CCD \u0C86\u0CAB\u0CCD'
                                    : langCode == 'hi'
                                        ? '\u0935\u0949\u092F\u0938 \u0928\u0947\u0935\u093F\u0917\u0947\u0936\u0928 \u092C\u0902\u0926 \u0939\u0948'
                                        : 'Voice Navigation Off'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          if (voiceProvider.recognizedText.isNotEmpty)
                            Text(
                              '"${voiceProvider.recognizedText}"',
                              style: const TextStyle(
                                fontSize: 15,
                                fontStyle: FontStyle.italic,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Switch(
                      value: voiceProvider.voiceNavEnabled,
                      activeColor: AppTheme.primaryColor,
                      onChanged: (val) {
                        voiceProvider.setVoiceNavEnabled(val);
                        if (val) {
                          _beginAutoListening(langCode, voiceProvider);
                        } else {
                          voiceProvider.stopListening();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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