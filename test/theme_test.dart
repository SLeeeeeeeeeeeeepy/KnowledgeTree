import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/app.dart';
import 'package:knowledge_tree/core/theme/app_theme.dart';
import 'package:knowledge_tree/core/theme/theme_provider.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/presentation/providers/topic_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppTheme', () {
    test('light theme has light brightness', () {
      final theme = AppTheme.light();
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.brightness, Brightness.light);
    });

    test('dark theme has dark brightness', () {
      final theme = AppTheme.dark();
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
    });
  });

  group('ThemeModeNotifier', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to ThemeMode.system when no preference saved', () async {
      final prefs = await SharedPreferences.getInstance();
      final notifier = ThemeModeNotifier(prefs);

      expect(notifier.state, ThemeMode.system);
    });

    test('initializes with saved dark mode preference', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final notifier = ThemeModeNotifier(prefs);

      expect(notifier.state, ThemeMode.dark);
    });

    test('initializes with saved light mode preference', () async {
      SharedPreferences.setMockInitialValues({'app_theme_mode': 'light'});
      final prefs = await SharedPreferences.getInstance();
      final notifier = ThemeModeNotifier(prefs);

      expect(notifier.state, ThemeMode.light);
    });

    test('setThemeMode updates state and persists', () async {
      final prefs = await SharedPreferences.getInstance();
      final notifier = ThemeModeNotifier(prefs);

      await notifier.setThemeMode(ThemeMode.dark);
      expect(notifier.state, ThemeMode.dark);
      expect(prefs.getString('app_theme_mode'), 'dark');

      await notifier.setThemeMode(ThemeMode.light);
      expect(notifier.state, ThemeMode.light);
      expect(prefs.getString('app_theme_mode'), 'light');

      await notifier.setThemeMode(ThemeMode.system);
      expect(notifier.state, ThemeMode.system);
      expect(prefs.getString('app_theme_mode'), 'system');
    });

    test('toggleTheme toggles between light and dark', () async {
      final prefs = await SharedPreferences.getInstance();
      final notifier = ThemeModeNotifier(prefs);

      // Default is system -> toggles to dark
      await notifier.toggleTheme();
      expect(notifier.state, ThemeMode.dark);

      // Dark -> toggles to light
      await notifier.toggleTheme();
      expect(notifier.state, ThemeMode.light);

      // Light -> toggles to dark
      await notifier.toggleTheme();
      expect(notifier.state, ThemeMode.dark);
    });
  });

  group('Theme switching widget test', () {
    testWidgets('App updates themeMode when provider changes', (tester) async {
      SharedPreferences.setMockInitialValues({
        'app_theme_mode': 'light',
        'has_completed_onboarding': true,
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            allTopicsProvider.overrideWith((ref) => Stream.value(<Topic>[])),
          ],
          child: const KnowledgeTreeApp(),
        ),
      );
      await tester.pumpAndSettle();

      final materialAppFinder = find.byType(MaterialApp);
      expect(materialAppFinder, findsOneWidget);
      MaterialApp app = tester.widget(materialAppFinder);
      expect(app.themeMode, ThemeMode.light);

      // Tap the theme toggle button in AppBar
      final toggleFinder = find.byTooltip('Toggle Theme');
      expect(toggleFinder, findsOneWidget);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      app = tester.widget(materialAppFinder);
      expect(app.themeMode, ThemeMode.dark);
      expect(prefs.getString('app_theme_mode'), 'dark');
    });
  });
}
