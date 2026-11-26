import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:knowledge_tree/core/theme/theme_provider.dart';
import 'package:knowledge_tree/features/practice/domain/practice_session.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class PracticeSettings {
  const PracticeSettings({
    this.scope = PracticeScope.topicAndDescendants,
    this.direction = PracticeDirection.random,
  });

  final PracticeScope scope;
  final PracticeDirection direction;

  PracticeSettings copyWith({PracticeScope? scope, PracticeDirection? direction}) {
    return PracticeSettings(
      scope: scope ?? this.scope,
      direction: direction ?? this.direction,
    );
  }
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

const _kScopeKey = 'practice_scope';
const _kDirectionKey = 'practice_direction';

class PracticeSettingsNotifier extends StateNotifier<PracticeSettings> {
  PracticeSettingsNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;

  static PracticeSettings _load(SharedPreferences prefs) {
    final scopeStr = prefs.getString(_kScopeKey);
    final dirStr = prefs.getString(_kDirectionKey);

    final scope = scopeStr == 'topicOnly'
        ? PracticeScope.topicOnly
        : PracticeScope.topicAndDescendants;

    final direction = switch (dirStr) {
      'forward' => PracticeDirection.forward,
      'reverse' => PracticeDirection.reverse,
      _ => PracticeDirection.random,
    };

    return PracticeSettings(scope: scope, direction: direction);
  }

  void setScope(PracticeScope scope) {
    _prefs.setString(_kScopeKey, scope == PracticeScope.topicOnly ? 'topicOnly' : 'topicAndDescendants');
    state = state.copyWith(scope: scope);
  }

  void setDirection(PracticeDirection direction) {
    final dirStr = switch (direction) {
      PracticeDirection.forward => 'forward',
      PracticeDirection.reverse => 'reverse',
      PracticeDirection.random => 'random',
    };
    _prefs.setString(_kDirectionKey, dirStr);
    state = state.copyWith(direction: direction);
  }
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------

final practiceSettingsProvider =
    StateNotifierProvider<PracticeSettingsNotifier, PracticeSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return PracticeSettingsNotifier(prefs);
});
