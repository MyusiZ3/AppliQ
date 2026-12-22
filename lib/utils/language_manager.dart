import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  id,
  en,
  ja,
  ko,
}

class LanguageManager {
  static final ValueNotifier<AppLanguage> notifier = ValueNotifier(systemLanguage);

  static AppLanguage get systemLanguage {
    final code = PlatformDispatcher.instance.locale.languageCode;
    return code == 'id' || code == 'in' ? AppLanguage.id : AppLanguage.en;
  }

  static String get currentName => _languageName(current);

  static String _languageName(AppLanguage language) => switch (language) {
        AppLanguage.id => 'Bahasa Indonesia',
        AppLanguage.en => 'English',
        AppLanguage.ja => '日本語',
        AppLanguage.ko => '한국어',
      };

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('app_language_code');
    final legacy = prefs.getString('app_language');
    notifier.value = switch (savedCode) {
      'id' => AppLanguage.id,
      'en' => AppLanguage.en,
      'ja' => AppLanguage.ja,
      'ko' => AppLanguage.ko,
      _ => switch (legacy) {
          'Bahasa Indonesia' => AppLanguage.id,
          'English' => AppLanguage.en,
          'Japanese' || '日本語' => AppLanguage.ja,
          'Korean' || '한국어' => AppLanguage.ko,
          _ => systemLanguage,
        },
    };
  }

  static Future<void> setLanguage(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language_code', language.name);
    await prefs.setString('app_language', _languageName(language));
    notifier.value = language;
  }

  static bool get isEnglish => notifier.value == AppLanguage.en;
  static bool get isIndonesian => notifier.value == AppLanguage.id;
  static bool get isJapanese => notifier.value == AppLanguage.ja;
  static bool get isKorean => notifier.value == AppLanguage.ko;
  static AppLanguage get current => notifier.value;
}
