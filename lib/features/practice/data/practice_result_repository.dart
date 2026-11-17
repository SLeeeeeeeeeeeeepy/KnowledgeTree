import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/practice_result.dart';
import 'practice_result_dao.dart';

class PracticeResultRepository {
  PracticeResultRepository(AppDatabase db) : _dao = PracticeResultDao(db);

  final PracticeResultDao _dao;

  static const _uuid = Uuid();

  Future<void> saveResult({
    required String questionId,
    String? direction,
    required PracticeRating rating,
  }) async {
    final result = PracticeResult(
      id: _uuid.v4(),
      questionId: questionId,
      direction: direction,
      rating: rating,
      answeredAt: DateTime.now().toUtc(),
    );
    await _dao.insertResult(result);
  }

  Future<List<PracticeResult>> getResultsForQuestion(String questionId) =>
      _dao.getResultsForQuestion(questionId);

  Future<List<PracticeResult>> getResultsForQuestions(List<String> questionIds) =>
      _dao.getResultsForQuestions(questionIds);

  Future<QuestionStats> getStatsForQuestion(String questionId) async {
    final results = await _dao.getResultsForQuestion(questionId);
    if (results.isEmpty) {
      return QuestionStats(questionId: questionId, totalAttempts: 0);
    }
    return QuestionStats(
      questionId: questionId,
      totalAttempts: results.length,
      latestRating: results.first.rating,
      lastPracticed: results.first.answeredAt,
    );
  }

  Future<Map<String, QuestionStats>> getStatsForQuestions(
      List<String> questionIds) async {
    final results = await _dao.getResultsForQuestions(questionIds);
    final map = <String, List<PracticeResult>>{};
    for (final r in results) {
      map.putIfAbsent(r.questionId, () => []).add(r);
    }

    final stats = <String, QuestionStats>{};
    for (final id in questionIds) {
      final qResults = map[id] ?? [];
      if (qResults.isEmpty) {
        stats[id] = QuestionStats(questionId: id, totalAttempts: 0);
      } else {
        // Results are already sorted desc
        stats[id] = QuestionStats(
          questionId: id,
          totalAttempts: qResults.length,
          latestRating: qResults.first.rating,
          lastPracticed: qResults.first.answeredAt,
        );
      }
    }
    return stats;
  }

  Future<List<PracticeResult>> getRecentResults({int limit = 20}) =>
      _dao.getRecentResults(limit: limit);

  Future<void> deleteAllResults() => _dao.deleteAllResults();
}
