import 'package:flutter/material.dart';


// App settings that every screen can read.
class AppSettings {
  // 'English' or 'Arabic' (saved in Firestore: users/{uid}.language)
  static String language = 'English';

  // Added to the end of every question we send to Gemini.
  static String get languageNote {
    if (language == 'Arabic') {
      return 'LANGUAGE: Write ALL the text in Egyptian Arabic dialect '
          '(عامية مصرية بسيطة زي ما المدرس المصري بيشرح، مش فصحى), '
          'e.g. "يعني إيه", "خلي بالك", "تعالى نشوف". '
          'Only technical words, code, names and links stay in English.';
    }
    return 'LANGUAGE: Write ALL the text in simple, clear English only. '
        'Do not use any Arabic words.';
  }
  // Arabic text is read from right to left.
  static TextDirection get textDirection =>
      language == 'Arabic' ? TextDirection.rtl : TextDirection.ltr;

  // Picks the English or the Arabic words, so the study screens
  // (roadmap, lesson, quiz) are fully Arabic when Arabic is chosen.
  static String tr(String english, String arabic) =>
      language == 'Arabic' ? arabic : english;

  // After the language changes: build every open screen again,
  // so all the words show in the new language at once.
  // MainPage sets this: it translates the saved roadmaps to the new language.
  static VoidCallback? onLanguageChanged;

  static void refreshScreens() {
    onLanguageChanged?.call();
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
  }

  // Right to left only if the text has Arabic letters in it.
  static TextDirection directionOf(String text) =>
      RegExp(r'[؀-ۿ]').hasMatch(text)
          ? TextDirection.rtl
          : TextDirection.ltr;
}
