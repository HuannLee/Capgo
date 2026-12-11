import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppPreferencesState {
  final ThemeMode themeMode;
  final double fontScale;
  final bool reduceMotion;
  final Locale locale;
  final String languageMode; // 'vi' | 'en' | 'system'

  const AppPreferencesState({
    this.themeMode = ThemeMode.light,
    this.fontScale = 1.0,
    this.reduceMotion = false,
    this.locale = const Locale('vi'),
    this.languageMode = 'vi',
  });

  String get fontScaleKey {
    if (fontScale <= 0.92) return 'small';
    if (fontScale >= 1.1) return 'large';
    return 'medium';
  }

  String get themeModeKey => switch (themeMode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };

  AppPreferencesState copyWith({
    ThemeMode? themeMode,
    double? fontScale,
    bool? reduceMotion,
    Locale? locale,
    String? languageMode,
  }) {
    return AppPreferencesState(
      themeMode: themeMode ?? this.themeMode,
      fontScale: fontScale ?? this.fontScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      locale: locale ?? this.locale,
      languageMode: languageMode ?? this.languageMode,
    );
  }
}

class ThemeController extends Notifier<AppPreferencesState> {
  @override
  AppPreferencesState build() => const AppPreferencesState();

  void setThemeMode(ThemeMode mode) => state = state.copyWith(themeMode: mode);

  void setFontScale(double scale) => state = state.copyWith(fontScale: scale);

  void setReduceMotion(bool value) =>
      state = state.copyWith(reduceMotion: value);

  void setLocale(Locale locale) => state = state.copyWith(
        locale: locale,
        languageMode: locale.languageCode == 'en' ? 'en' : 'vi',
      );

  void setLanguageMode(String mode) {
    final nextLocale = switch (mode) {
      'en' => const Locale('en'),
      'vi' => const Locale('vi'),
      _ => state.locale,
    };
    state = state.copyWith(languageMode: mode, locale: nextLocale);
  }

  void applyStoragePreferences({
    required String themeMode,
    required String fontScaleKey,
    required bool reduceMotion,
    required String language,
  }) {
    final mode = switch (themeMode) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final scale = switch (fontScaleKey) {
      'small' => 0.9,
      'large' => 1.15,
      _ => 1.0,
    };
    final locale = switch (language) {
      'en' => const Locale('en'),
      'vi' => const Locale('vi'),
      _ => state.locale,
    };
    state = state.copyWith(
      themeMode: mode,
      fontScale: scale,
      reduceMotion: reduceMotion,
      languageMode: language,
      locale: locale,
    );
  }
}

final themeControllerProvider =
    NotifierProvider<ThemeController, AppPreferencesState>(ThemeController.new);
