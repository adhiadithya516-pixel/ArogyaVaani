import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _prefKey = 'selected_language_code';
  Locale _locale = const Locale('kn');

  LanguageProvider() {
    _loadSavedLanguage();
  }

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isKannada => _locale.languageCode == 'kn';
  bool get isHindi => _locale.languageCode == 'hi';
  bool get isEnglish => _locale.languageCode == 'en';

  Future<void> _loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(_prefKey);
    if (savedCode != null &&
        (savedCode == 'kn' || savedCode == 'hi' || savedCode == 'en')) {
      _locale = Locale(savedCode);
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    if (code != 'kn' && code != 'hi' && code != 'en') return;
    _locale = Locale(code);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, code);
  }

  Future<void> toggleLanguage() async {
    if (isKannada) {
      await setLanguage('hi');
    } else if (isHindi) {
      await setLanguage('en');
    } else {
      await setLanguage('kn');
    }
  }
}