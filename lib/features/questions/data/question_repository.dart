import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/question.dart';
import 'question_dao.dart';

class QuestionRepository {
  QuestionRepository(AppDatabase db) : _dao = QuestionDao(db);

  final QuestionDao _dao;

  static const _uuid = Uuid();

  Stream<List<Question>> watchQuestionsForTopic(String topicId) =>
      _dao.watchQuestionsForTopic(topicId);

  Future<List<Question>> getQuestionsForTopic(String topicId) =>
      _dao.getQuestionsForTopic(topicId);

  Future<List<Question>> getQuestionsForTopics(List<String> topicIds) =>
      _dao.getQuestionsForTopics(topicIds);

  Future<Question?> getQuestionById(String id) => _dao.getQuestionById(id);

  Future<Question> createQuestion({
    required String topicId,
    required QuestionType type,
    required String prompt,
    required String expectedAnswer,
  }) async {
    final now = DateTime.now().toUtc();
    final q = Question(
      id: _uuid.v4(),
      topicId: topicId,
      type: type,
      prompt: prompt.trim(),
      expectedAnswer: expectedAnswer.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _dao.insertQuestion(q);
    return q;
  }

  Future<void> updateQuestion(Question question) async {
    final updated = question.copyWith(updatedAt: DateTime.now().toUtc());
    await _dao.updateQuestion(updated);
  }

  Future<void> deleteQuestion(String id) async {
    await _dao.deleteQuestion(id);
  }
}
