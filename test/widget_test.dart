import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knowledge_tree/app.dart';
import 'package:knowledge_tree/core/theme/theme_provider.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/presentation/providers/topic_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('KnowledgeTreeApp smoke test renders home empty state', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTopicsProvider.overrideWith((ref) => Stream.value(<Topic>[])),
        ],
        child: const KnowledgeTreeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Knowledge Tree'), findsOneWidget);
    expect(find.text('No topics yet'), findsOneWidget);
  });

  testWidgets('onboarding explains the app and Get started opens home', (tester) async {
    SharedPreferences.setMockInitialValues({});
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

    expect(find.text('Your knowledge, in one tree'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Cards with two sides'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Import a text file'), findsOneWidget);
    expect(find.textContaining('question :: answer'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Practice until it sticks'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('No topics yet'), findsOneWidget);
    expect(prefs.getBool('has_completed_onboarding'), isTrue);
  });
}
