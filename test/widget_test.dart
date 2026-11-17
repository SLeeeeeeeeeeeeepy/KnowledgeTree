import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knowledge_tree/app.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/presentation/providers/topic_providers.dart';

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
}
