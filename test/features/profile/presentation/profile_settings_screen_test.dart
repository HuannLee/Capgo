import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/theme/theme_controller.dart';
import 'package:capgo/features/profile/presentation/controllers/profile_controller.dart';
import 'package:capgo/features/profile/presentation/screens/menu_screen.dart';
import 'package:capgo/features/profile/presentation/screens/settings_preferences_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileController extends ProfileController {
  @override
  ProfileState build() => const ProfileState();
}

void main() {
  testWidgets(
      'SettingsPreferencesScreen switches Dark Mode and English immediately',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileControllerProvider.overrideWith(_FakeProfileController.new),
        ],
        child: Consumer(
          builder: (_, ref, _) {
            final prefs = ref.watch(themeControllerProvider);
            return MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: prefs.themeMode,
              locale: prefs.locale,
              home: const SettingsPreferencesScreen(initialTab: 1),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cài đặt hệ thống'), findsOneWidget);
    expect(find.text('Tối'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.text('Tối'));
    await tester.pump();
    await tester.tap(find.text('English'));
    await tester.pump();

    expect(find.text('Settings & Preferences'), findsOneWidget);
    expect(find.text('Live Preview'), findsOneWidget);
  });

  testWidgets('MenuScreen supports live Vietnamese and English labels',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (_, ref, _) {
            final prefs = ref.watch(themeControllerProvider);
            return MaterialApp(
              theme: AppTheme.lightTheme,
              locale: prefs.locale,
              home: const MenuScreen(),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Trang cá nhân (08.01)'), findsOneWidget);
    expect(find.text('Tài chính sinh viên & OCR (06.01)'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MenuScreen)),
    );
    container.read(themeControllerProvider.notifier).setLocale(const Locale('en'));
    await tester.pump();

    expect(find.text('Personal Profile (08.01)'), findsOneWidget);
    expect(find.text('Student Finance & Receipt OCR (06.01)'), findsOneWidget);
  });
}
