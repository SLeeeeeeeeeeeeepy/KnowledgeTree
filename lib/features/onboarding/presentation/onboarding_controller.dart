import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/theme_provider.dart';

/// Remembers whether the first-run introduction has been dismissed.
class OnboardingController extends ChangeNotifier {
  OnboardingController(SharedPreferences? prefs)
      : _prefs = prefs,
        completed = prefs == null || (prefs.getBool(_key) ?? false);

  static const _key = 'has_completed_onboarding';

  final SharedPreferences? _prefs;
  bool completed;

  Future<void> complete() async {
    if (completed) return;
    completed = true;
    await _prefs?.setBool(_key, true);
    notifyListeners();
  }
}

final onboardingControllerProvider = Provider<OnboardingController>((ref) {
  SharedPreferences? prefs;
  try {
    prefs = ref.watch(sharedPreferencesProvider);
  } catch (_) {
    prefs = null;
  }
  final controller = OnboardingController(prefs);
  ref.onDispose(controller.dispose);
  return controller;
});
