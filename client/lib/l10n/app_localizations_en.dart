// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ArogyaVani';

  @override
  String get welcomeTitle => 'Welcome to ArogyaVani';

  @override
  String get welcomeSubtitle => 'Your Voice-First Health Companion';

  @override
  String get getStarted => 'Get Started';

  @override
  String get tapToSpeak => 'Tap & Speak';

  @override
  String get listening => 'Listening...';

  @override
  String get medicineGuide => 'Medicine Guide';

  @override
  String get medicineSubtitle => 'Scan or check your tablets';

  @override
  String get labReports => 'Lab Reports';

  @override
  String get reportsSubtitle => 'Understand blood & lab tests';

  @override
  String get symptomChecker => 'Symptom Checker';

  @override
  String get symptomsSubtitle => 'Speak how you are feeling';

  @override
  String get navHome => 'Home';

  @override
  String get navReports => 'Reports';

  @override
  String get navMedicine => 'Medicine';

  @override
  String get navSymptoms => 'Symptoms';

  @override
  String get navProfile => 'Profile';

  @override
  String get safetyDisclaimer =>
      'Medical Disclaimer: ArogyaVani provides health information only and is not a substitute for professional medical advice. Always consult a qualified doctor.';
}
