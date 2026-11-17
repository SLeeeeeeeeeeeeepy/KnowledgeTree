import 'package:knowledge_tree/features/questions/data/question_repository.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';
import 'package:knowledge_tree/features/topics/data/topic_repository.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';

class SampleDataLoader {
  static const List<(String, String)> englishVocabulary = [
    ('apple', 'яблоко'),
    ('orange', 'апельсин'),
    ('fruit', 'фрукт'),
    ('food', 'еда'),
    ('eat', 'есть'),
    ('drink', 'пить'),
    ('water', 'вода'),
    ('juice', 'сок'),
    ('sweet', 'сладкий'),
    ('sour', 'кислый'),
    ('fresh', 'свежий'),
    ('healthy', 'здоровый'),
    ('health', 'здоровье'),
    ('body', 'тело'),
    ('head', 'голова'),
    ('hand', 'рука'),
    ('foot', 'ступня'),
    ('walk', 'ходить'),
    ('run', 'бегать'),
    ('fast', 'быстрый'),
    ('quick', 'быстрый'),
    ('slow', 'медленный'),
    ('strong', 'сильный'),
    ('powerful', 'мощный'),
    ('weak', 'слабый'),
    ('smart', 'умный'),
    ('clever', 'умный'),
    ('intelligent', 'умный'),
    ('stupid', 'глупый'),
    ('easy', 'лёгкий'),
    ('simple', 'простой'),
    ('difficult', 'сложный'),
    ('hard', 'трудный'),
    ('begin', 'начинать'),
    ('start', 'начинать'),
    ('finish', 'заканчивать'),
    ('end', 'конец'),
    ('continue', 'продолжать'),
    ('stop', 'останавливать'),
    ('learn', 'учить'),
    ('study', 'изучать'),
    ('knowledge', 'знание'),
    ('information', 'информация'),
    ('book', 'книга'),
    ('read', 'читать'),
    ('write', 'писать'),
    ('word', 'слово'),
    ('language', 'язык'),
    ('English', 'английский'),
    ('Russian', 'русский'),
  ];

  /// Loads sample data into the database.
  /// If [skipIfExists] is true, topics that already exist by name will not be recreated.
  static Future<void> loadSampleData(
    TopicRepository topicRepo,
    QuestionRepository questionRepo, {
    bool skipIfExists = true,
  }) async {
    final existingTopics = await topicRepo.getAllTopics();

    // -------------------------------------------------------------------------
    // 1. First topic: English Vocabulary (50 bidirectional cards)
    // -------------------------------------------------------------------------
    const englishTitle = 'Английские слова';
    Topic? englishTopic =
        existingTopics.where((t) => t.title == englishTitle && t.parentId == null).firstOrNull;

    if (englishTopic == null || !skipIfExists) {
      englishTopic = await topicRepo.createTopic(
        title: englishTitle,
        description: 'Базовые английские слова и выражения (двусторонние карточки)',
      );

      for (final (prompt, answer) in englishVocabulary) {
        await questionRepo.createQuestion(
          topicId: englishTopic.id,
          type: QuestionType.bidirectional,
          prompt: prompt,
          expectedAnswer: answer,
        );
      }
    }

    // -------------------------------------------------------------------------
    // 2. Second topic: История США (with subtopics and event cards)
    // -------------------------------------------------------------------------
    const usHistoryTitle = 'История США';
    Topic? usHistoryTopic =
        existingTopics.where((t) => t.title == usHistoryTitle && t.parentId == null).firstOrNull;

    if (usHistoryTopic == null || !skipIfExists) {
      usHistoryTopic = await topicRepo.createTopic(
        title: usHistoryTitle,
        description: 'Хронология ключевых событий истории США',
      );

      // --- Колониальный период ---
      final colonial = await topicRepo.createTopic(
        parentId: usHistoryTopic.id,
        title: 'Колониальный период',
      );

      final colFounding = await topicRepo.createTopic(
        parentId: colonial.id,
        title: 'Основание колоний',
      );
      await _addQuestions(questionRepo, colFounding.id, [
        ('1607', 'основание Джеймстауна'),
        ('1620', 'прибытие «Мэйфлауэра» и основание Плимутской колонии'),
      ]);

      final colRev = await topicRepo.createTopic(
        parentId: colonial.id,
        title: 'Американская революция',
      );
      await _addQuestions(questionRepo, colRev.id, [
        ('1765', 'принятие Гербового акта'),
        ('1773', 'Бостонское чаепитие'),
        ('1775', 'начало Войны за независимость'),
        ('1776', 'принятие Декларации независимости'),
        ('1783', 'Парижский мирный договор'),
      ]);

      // --- Создание государства ---
      final stateFormation = await topicRepo.createTopic(
        parentId: usHistoryTopic.id,
        title: 'Создание государства',
      );

      final constitution = await topicRepo.createTopic(
        parentId: stateFormation.id,
        title: 'Конституция',
      );
      await _addQuestions(questionRepo, constitution.id, [
        ('1787', 'принятие Конституции США'),
        ('1789', 'вступление Конституции в силу'),
      ]);

      final earlyPresidents = await topicRepo.createTopic(
        parentId: stateFormation.id,
        title: 'Ранние президенты',
      );
      await _addQuestions(questionRepo, earlyPresidents.id, [
        ('1789', 'Джордж Вашингтон становится первым президентом'),
        ('1801', 'Томас Джефферсон становится президентом'),
        ('1803', 'покупка Луизианы'),
      ]);

      // --- XIX век ---
      final century19 = await topicRepo.createTopic(
        parentId: usHistoryTopic.id,
        title: 'XIX век',
      );

      final war1812 = await topicRepo.createTopic(
        parentId: century19.id,
        title: 'Война 1812 года',
      );
      await _addQuestions(questionRepo, war1812.id, [
        ('1812', 'начало войны с Великобританией'),
        ('1815', 'битва за Новый Орлеан'),
      ]);

      final expansion = await topicRepo.createTopic(
        parentId: century19.id,
        title: 'Территориальное расширение',
      );
      await _addQuestions(questionRepo, expansion.id, [
        ('1845', 'присоединение Техаса'),
        ('1846', 'начало американо-мексиканской войны'),
        ('1848', 'завершение американо-мексиканской войны'),
      ]);

      final civilWar = await topicRepo.createTopic(
        parentId: century19.id,
        title: 'Гражданская война',
      );
      await _addQuestions(questionRepo, civilWar.id, [
        ('1861', 'начало Гражданской войны'),
        ('1863', 'Прокламация об освобождении рабов'),
        ('1863', 'битва при Геттисберге'),
        ('1865', 'капитуляция армии Ли'),
      ]);

      // --- XX век ---
      final century20 = await topicRepo.createTopic(
        parentId: usHistoryTopic.id,
        title: 'XX век',
      );

      final ww1 = await topicRepo.createTopic(
        parentId: century20.id,
        title: 'Первая мировая война',
      );
      await _addQuestions(questionRepo, ww1.id, [
        ('1917', 'вступление США в Первую мировую войну'),
        ('1918', 'окончание участия США в войне'),
      ]);

      final greatDepression = await topicRepo.createTopic(
        parentId: century20.id,
        title: 'Великая депрессия',
      );
      await _addQuestions(questionRepo, greatDepression.id, [
        ('1929', 'крах фондового рынка'),
        ('1933', 'начало «Нового курса» Рузвельта'),
      ]);

      final ww2 = await topicRepo.createTopic(
        parentId: century20.id,
        title: 'Вторая мировая война',
      );
      await _addQuestions(questionRepo, ww2.id, [
        ('1941', 'нападение на Перл-Харбор'),
        ('1941', 'вступление США во Вторую мировую войну'),
        ('1944', 'высадка в Нормандии'),
        ('1945', 'капитуляция Японии'),
      ]);

      final coldWar = await topicRepo.createTopic(
        parentId: century20.id,
        title: 'Холодная война',
      );
      await _addQuestions(questionRepo, coldWar.id, [
        ('1947', 'начало доктрины Трумэна'),
        ('1961', 'начало строительства Берлинской стены'),
        ('1962', 'Карибский кризис'),
        ('1969', 'высадка человека на Луне'),
      ]);

      // --- XXI век ---
      final century21 = await topicRepo.createTopic(
        parentId: usHistoryTopic.id,
        title: 'XXI век',
      );

      final centuryBeginning = await topicRepo.createTopic(
        parentId: century21.id,
        title: 'Начало века',
      );
      await _addQuestions(questionRepo, centuryBeginning.id, [
        ('2001', 'террористические атаки 11 сентября'),
        ('2001', 'начало войны в Афганистане'),
      ]);

      final iraqWar = await topicRepo.createTopic(
        parentId: century21.id,
        title: 'Война в Ираке',
      );
      await _addQuestions(questionRepo, iraqWar.id, [
        ('2003', 'начало вторжения в Ирак'),
        ('2011', 'вывод американских войск из Ирака'),
      ]);
    }
  }

  static Future<void> _addQuestions(
    QuestionRepository questionRepo,
    String topicId,
    List<(String, String)> items,
  ) async {
    for (final (prompt, answer) in items) {
      await questionRepo.createQuestion(
        topicId: topicId,
        type: QuestionType.bidirectional,
        prompt: prompt,
        expectedAnswer: answer,
      );
    }
  }
}
