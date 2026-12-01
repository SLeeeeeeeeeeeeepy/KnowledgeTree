import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/core/database/app_database.dart';
import 'package:knowledge_tree/core/theme/theme_provider.dart';
import 'package:knowledge_tree/features/questions/data/question_repository.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';
import 'package:knowledge_tree/features/questions/domain/question_import.dart';
import 'package:knowledge_tree/features/questions/presentation/providers/question_providers.dart';
import 'package:knowledge_tree/features/topics/data/topic_repository.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/presentation/providers/topic_providers.dart';
import 'package:knowledge_tree/features/topics/presentation/screens/topic_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('parseQuestionImportFile', () {
    test('parses one question per line and trims both sides', () {
      final result = parseQuestionImportFile(
        'Вопрос 1 :: Ответ 1\n'
        '  Вопрос 2  ::  Ответ 2  \n'
        'Вопрос 3 :: Ответ 3',
      );

      expect(result.questions, [
        const ImportedQuestion(prompt: 'Вопрос 1', answer: 'Ответ 1'),
        const ImportedQuestion(prompt: 'Вопрос 2', answer: 'Ответ 2'),
        const ImportedQuestion(prompt: 'Вопрос 3', answer: 'Ответ 3'),
      ]);
      expect(result.skippedLineNumbers, isEmpty);
    });

    test(
      'splits on the first separator and keeps later separators in the answer',
      () {
        final result = parseQuestionImportFile(
          'Hello  world :: foo  bar :: rest',
        );

        expect(result.questions, [
          const ImportedQuestion(
            prompt: 'Hello  world',
            answer: 'foo  bar :: rest',
          ),
        ]);
      },
    );

    test('ignores blank lines and does not count them as invalid', () {
      final result = parseQuestionImportFile('Q :: A\n\n   \n\t\nR :: B\n');

      expect(result.questions, [
        const ImportedQuestion(prompt: 'Q', answer: 'A'),
        const ImportedQuestion(prompt: 'R', answer: 'B'),
      ]);
      expect(result.skippedLineNumbers, isEmpty);
    });

    test('skips lines without a separator or with an empty side', () {
      final result = parseQuestionImportFile(
        'good :: answer\n'
        'missing separator\n'
        ':: no question\n'
        'no answer ::   \n'
        '   ::   \n'
        '  kept  ::  value  \n',
      );

      expect(result.questions, [
        const ImportedQuestion(prompt: 'good', answer: 'answer'),
        const ImportedQuestion(prompt: 'kept', answer: 'value'),
      ]);
      expect(result.skippedLineNumbers, [2, 3, 4, 5]);
    });

    test('accepts Windows and old Mac line endings', () {
      final result = parseQuestionImportFile('A :: 1\r\nB :: 2\rC :: 3');

      expect(result.questions.map((q) => q.prompt), ['A', 'B', 'C']);
    });

    test('strips a leading UTF-8 BOM before reading the first question', () {
      final result = parseQuestionImportFile('\uFEFFВопрос :: Ответ');

      expect(result.questions, [
        const ImportedQuestion(prompt: 'Вопрос', answer: 'Ответ'),
      ]);
    });
  });

  group('decodeQuestionImportBytes', () {
    test('decodes UTF-8 text, including a BOM', () {
      final bytes = Uint8List.fromList([
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('Q :: A'),
      ]);

      final parsed = parseQuestionImportFile(decodeQuestionImportBytes(bytes));
      expect(parsed.questions, [
        const ImportedQuestion(prompt: 'Q', answer: 'A'),
      ]);
    });

    test('rejects bytes that are not UTF-8', () {
      expect(
        () => decodeQuestionImportBytes(Uint8List.fromList([0xFF])),
        throwsFormatException,
      );
    });
  });

  group('QuestionRepository.importQuestionsFromText', () {
    late AppDatabase db;
    late TopicRepository topicRepo;
    late QuestionRepository questionRepo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      topicRepo = TopicRepository(db);
      questionRepo = QuestionRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'adds only valid lines to the selected topic, in file order',
      () async {
        final topic = await topicRepo.createTopic(title: 'Vocabulary');
        final other = await topicRepo.createTopic(title: 'Other branch');

        const content =
            'Q1 :: A1\n'
            '\n'
            'bad line\n'
            '  Q2  ::  A2 :: extra  \n'
            ':: no question\n'
            'no answer ::   \n';

        final result = await questionRepo.importQuestionsFromText(
          topicId: topic.id,
          content: content,
        );

        expect(result.imported, 2);
        expect(result.skippedLineNumbers, [3, 5, 6]);

        final saved = await questionRepo.getQuestionsForTopic(topic.id);
        expect(saved.map((q) => q.prompt), ['Q1', 'Q2']);
        expect(saved.map((q) => q.expectedAnswer), ['A1', 'A2 :: extra']);
        expect(saved.every((q) => q.topicId == topic.id), isTrue);
        expect(
          saved.every((q) => q.type == QuestionType.bidirectional),
          isTrue,
        );
        expect(saved[0].createdAt.isBefore(saved[1].createdAt), isTrue);
        expect(await questionRepo.getQuestionsForTopic(other.id), isEmpty);
      },
    );

    test('writes nothing when every line is blank or invalid', () async {
      final topic = await topicRepo.createTopic(title: 'Empty');

      final result = await questionRepo.importQuestionsFromText(
        topicId: topic.id,
        content: '\n   \nnot a pair\n:: \n',
      );

      expect(result.imported, 0);
      expect(result.skippedLineNumbers, [3, 4]);
      expect(await questionRepo.getQuestionsForTopic(topic.id), isEmpty);
    });
  });

  testWidgets('open topic offers import into that topic', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final topic = Topic(
      id: 't1',
      title: 'Vocabulary',
      createdAt: DateTime.utc(2024),
      updatedAt: DateTime.utc(2024),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          topicByIdProvider.overrideWith((ref, id) async => topic),
          allTopicsProvider.overrideWith((ref) => Stream.value([topic])),
          questionsForTopicProvider.overrideWith(
            (ref, id) => Stream.value(const []),
          ),
        ],
        child: const MaterialApp(home: TopicDetailScreen(topicId: 't1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('Import'), findsOneWidget);
    expect(find.textContaining('Question :: Answer'), findsOneWidget);
  });
}
