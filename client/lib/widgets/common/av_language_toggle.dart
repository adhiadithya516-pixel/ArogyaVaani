import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/language_provider.dart';

class AvLanguageToggle extends StatelessWidget {
  const AvLanguageToggle({super.key});

  String _nextLabel(LanguageProvider lang) {
    if (lang.isKannada) return '\u0939\u093F\u0928\u094D\u0926\u0940';
    if (lang.isHindi) return 'EN';
    return '\u0C95\u0CA8\u0CCD\u0CA8\u0CA1';
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    return OutlinedButton(
      onPressed: () => langProvider.toggleLanguage(),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white, width: 1.5),
        minimumSize: const Size(84, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        _nextLabel(langProvider),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    );
  }
}