import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _prefKey = 'selected_language_code';

  Locale _locale = const Locale('kn');

  // Prevents an older preference read from overwriting
  // a language selection made while loading.
  int _languageChangeVersion = 0;

  LanguageProvider() {
    _loadSavedLanguage();
  }

  Locale get locale => _locale;

  String get languageCode => _locale.languageCode;

  bool get isKannada => _locale.languageCode == 'kn';

  Future<void> _loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedCode = prefs.getString(_prefKey);

      if (_languageChangeVersion != 0) return;

      if (savedCode != null && (savedCode == 'kn' || savedCode == 'en')) {
        _locale = Locale(savedCode);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Could not load saved language: $e');
    }
  }

  Future<void> setLanguage(String code) async {
    if (code != 'kn' && code != 'en') return;

    _languageChangeVersion++;

    if (_locale.languageCode != code) {
      _locale = Locale(code);
      notifyListeners();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, code);
    } catch (e) {
      debugPrint('Could not save selected language: $e');
    }
  }

  Future<void> toggleLanguage() async {
    await setLanguage(isKannada ? 'en' : 'kn');
  }
}
