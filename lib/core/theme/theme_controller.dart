import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppPreferencesState {
  final ThemeMode themeMode;
  final double fontScale;
  final bool reduceMotion;
  final Locale locale;

  const AppPreferencesState({
    this.themeMode = ThemeMode.light,
    this.fontScale = 1.0,
    this.reduceMotion = false,
    this.locale = const Locale('vi'),
  });

  AppPreferencesState copyWith({
    ThemeMode? themeMode,
    double? fontScale,
    bool? reduceMotion,
    Locale? locale,
  }) {
    return AppPreferencesState(
      themeMode: themeMode ?? this.themeMode,
      fontScale: fontScale ?? this.fontScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      locale: locale ?? this.locale,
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

  void setLocale(Locale locale) => state = state.copyWith(locale: locale);
}

final themeControllerProvider =
    NotifierProvider<ThemeController, AppPreferencesState>(ThemeController.new);
