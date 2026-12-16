import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_kn.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('kn'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ArogyaVani'**
  String get appTitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to ArogyaVani'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your Voice-First Health Companion'**
  String get welcomeSubtitle;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @tapToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Tap & Speak'**
  String get tapToSpeak;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get listening;

  /// No description provided for @medicineGuide.
  ///
  /// In en, this message translates to:
  /// **'Medicine Guide'**
  String get medicineGuide;

  /// No description provided for @medicineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan or check your tablets'**
  String get medicineSubtitle;

  /// No description provided for @medicineInstruction.
  ///
  /// In en, this message translates to:
  /// **'Take a clear photo of the medicine package or choose an image.'**
  String get medicineInstruction;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @chooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseImage;

  /// No description provided for @identifyMedicine.
  ///
  /// In en, this message translates to:
  /// **'Identify Medicine'**
  String get identifyMedicine;

  /// No description provided for @identifying.
  ///
  /// In en, this message translates to:
  /// **'Identifying…'**
  String get identifying;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get retry;

  /// No description provided for @medicineIdentified.
  ///
  /// In en, this message translates to:
  /// **'Medicine identified'**
  String get medicineIdentified;

  /// No description provided for @medicineUncertain.
  ///
  /// In en, this message translates to:
  /// **'Identification is inconclusive. We cannot confirm what this medicine is. Please check the package or ask a pharmacist.'**
  String get medicineUncertain;

  /// No description provided for @notMedicine.
  ///
  /// In en, this message translates to:
  /// **'This image does not appear to show medicine. Please choose a clear photo of a medicine package.'**
  String get notMedicine;

  /// No description provided for @medicineDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI-generated identification can be incorrect. Verify the medicine and all use with a pharmacist or qualified healthcare professional. Do not use this result to make treatment decisions.'**
  String get medicineDisclaimer;

  /// No description provided for @medicineHistory.
  ///
  /// In en, this message translates to:
  /// **'Previous identifications'**
  String get medicineHistory;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No previous medicine identifications.'**
  String get historyEmpty;

  /// No description provided for @historyError.
  ///
  /// In en, this message translates to:
  /// **'Medicine history could not be loaded. Please try again.'**
  String get historyError;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @readAloud.
  ///
  /// In en, this message translates to:
  /// **'Read result aloud'**
  String get readAloud;

  /// No description provided for @stopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get stopReading;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Audio playback is unavailable right now.'**
  String get voiceUnavailable;

  /// No description provided for @imageReadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to read this image. Choose another photo and try again.'**
  String get imageReadError;

  /// No description provided for @imagePickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the camera or gallery. Please try again.'**
  String get imagePickerError;

  /// No description provided for @medicineErrorAuth.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to use medicine identification.'**
  String get medicineErrorAuth;

  /// No description provided for @medicineErrorImage.
  ///
  /// In en, this message translates to:
  /// **'This image could not be accepted. Choose a clear JPEG or PNG medicine photo.'**
  String get medicineErrorImage;

  /// No description provided for @medicineErrorUpload.
  ///
  /// In en, this message translates to:
  /// **'The image could not be uploaded right now. Please try again.'**
  String get medicineErrorUpload;

  /// No description provided for @medicineErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Please try again.'**
  String get medicineErrorTimeout;

  /// No description provided for @medicineErrorConnection.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the medicine service. Please try again.'**
  String get medicineErrorConnection;

  /// No description provided for @medicineErrorResponse.
  ///
  /// In en, this message translates to:
  /// **'The medicine service returned an invalid result. Please try again.'**
  String get medicineErrorResponse;

  /// No description provided for @medicineErrorService.
  ///
  /// In en, this message translates to:
  /// **'Medicine identification failed. Please try again.'**
  String get medicineErrorService;

  /// No description provided for @labReports.
  ///
  /// In en, this message translates to:
  /// **'Lab Reports'**
  String get labReports;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Understand blood & lab tests'**
  String get reportsSubtitle;

  /// No description provided for @symptomChecker.
  ///
  /// In en, this message translates to:
  /// **'Symptom Checker'**
  String get symptomChecker;

  /// No description provided for @symptomsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak how you are feeling'**
  String get symptomsSubtitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get navMedicine;

  /// No description provided for @navSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Symptoms'**
  String get navSymptoms;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @safetyDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Medical Disclaimer: ArogyaVani provides health information only and is not a substitute for professional medical advice. Always consult a qualified doctor.'**
  String get safetyDisclaimer;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'kn'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'kn':
      return AppLocalizationsKn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
