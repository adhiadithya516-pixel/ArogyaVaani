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
  String get medicineInstruction =>
      'Take a clear photo of the medicine package or choose an image.';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get chooseImage => 'Choose from Gallery';

  @override
  String get identifyMedicine => 'Identify Medicine';

  @override
  String get identifying => 'Identifying…';

  @override
  String get retry => 'Try Again';

  @override
  String get medicineIdentified => 'Medicine identified';

  @override
  String get medicineUncertain =>
      'Identification is inconclusive. We cannot confirm what this medicine is. Please check the package or ask a pharmacist.';

  @override
  String get notMedicine =>
      'This image does not appear to show medicine. Please choose a clear photo of a medicine package.';

  @override
  String get medicineDisclaimer =>
      'AI-generated identification can be incorrect. Verify the medicine and all use with a pharmacist or qualified healthcare professional. Do not use this result to make treatment decisions.';

  @override
  String get medicineHistory => 'Previous identifications';

  @override
  String get historyEmpty => 'No previous medicine identifications.';

  @override
  String get historyError =>
      'Medicine history could not be loaded. Please try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get readAloud => 'Read result aloud';

  @override
  String get stopReading => 'Stop reading';

  @override
  String get voiceUnavailable => 'Audio playback is unavailable right now.';

  @override
  String get imageReadError =>
      'Unable to read this image. Choose another photo and try again.';

  @override
  String get imagePickerError =>
      'Could not open the camera or gallery. Please try again.';

  @override
  String get medicineErrorAuth =>
      'Please sign in to use medicine identification.';

  @override
  String get medicineErrorImage =>
      'This image could not be accepted. Choose a clear JPEG or PNG medicine photo.';

  @override
  String get medicineErrorUpload =>
      'The image could not be uploaded right now. Please try again.';

  @override
  String get medicineErrorTimeout => 'The request timed out. Please try again.';

  @override
  String get medicineErrorConnection =>
      'Could not connect to the medicine service. Please try again.';

  @override
  String get medicineErrorResponse =>
      'The medicine service returned an invalid result. Please try again.';

  @override
  String get medicineErrorService =>
      'Medicine identification failed. Please try again.';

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
