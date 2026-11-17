import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/core/database/app_database.dart';
import 'package:knowledge_tree/core/database/sample_data.dart';
import 'package:knowledge_tree/features/questions/data/question_repository.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';
import 'package:knowledge_tree/features/topics/data/topic_repository.dart';
import 'package:knowledge_tree/features/topics/domain/topic_tree_node.dart';

void main() {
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

  group('SampleDataLoader', () {
    test('loads English vocabulary and US History successfully', () async {
      await SampleDataLoader.loadSampleData(topicRepo, questionRepo);

      final topics = await topicRepo.getAllTopics();
      final rootTopics = topics.where((t) => t.parentId == null).toList();

      expect(rootTopics.map((t) => t.title), containsAll(['Английские слова', 'История США']));

      // Verify English topic
      final englishTopic = rootTopics.firstWhere((t) => t.title == 'Английские слова');
      final englishQuestions = await questionRepo.getQuestionsForTopic(englishTopic.id);
      expect(englishQuestions.length, 50);

      // Verify all are bidirectional
      for (final q in englishQuestions) {
        expect(q.type, QuestionType.bidirectional);
      }

      // Check first and last words
      expect(englishQuestions.any((q) => q.prompt == 'apple' && q.expectedAnswer == 'яблоко'), isTrue);
      expect(englishQuestions.any((q) => q.prompt == 'Russian' && q.expectedAnswer == 'русский'), isTrue);
      expect(englishQuestions.any((q) => q.prompt == 'knowledge' && q.expectedAnswer == 'знание'), isTrue);

      // Verify US History tree
      final usHistoryTopic = rootTopics.firstWhere((t) => t.title == 'История США');
      final forest = buildTopicForest(topics);
      final usHistoryNode = forest.firstWhere((n) => n.topic.id == usHistoryTopic.id);

      final periodTitles = usHistoryNode.children.map((c) => c.topic.title).toList();
      expect(periodTitles, containsAll([
        'Колониальный период',
        'Создание государства',
        'XIX век',
        'XX век',
        'XXI век',
      ]));

      // Verify subtree questions
      final allSubtreeIds = collectSubtreeIds(forest, usHistoryTopic.id);
      final historyQuestions = await questionRepo.getQuestionsForTopics(allSubtreeIds);

      // Verify specific history cards
      expect(historyQuestions.any((q) => q.prompt == '1607' && q.expectedAnswer == 'основание Джеймстауна'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '1776' && q.expectedAnswer == 'принятие Декларации независимости'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '1787' && q.expectedAnswer == 'принятие Конституции США'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '1861' && q.expectedAnswer == 'начало Гражданской войны'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '1945' && q.expectedAnswer == 'капитуляция Японии'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '1969' && q.expectedAnswer == 'высадка человека на Луне'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '2001' && q.expectedAnswer == 'террористические атаки 11 сентября'), isTrue);
      expect(historyQuestions.any((q) => q.prompt == '2011' && q.expectedAnswer == 'вывод американских войск из Ирака'), isTrue);
    });

    test('does not duplicate topics when skipIfExists is true', () async {
      await SampleDataLoader.loadSampleData(topicRepo, questionRepo);
      final countFirst = (await topicRepo.getAllTopics()).length;

      await SampleDataLoader.loadSampleData(topicRepo, questionRepo, skipIfExists: true);
      final countSecond = (await topicRepo.getAllTopics()).length;

      expect(countSecond, countFirst);
    });
  });
}
