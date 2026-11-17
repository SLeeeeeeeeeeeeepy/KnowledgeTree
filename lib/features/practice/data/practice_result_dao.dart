import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../domain/practice_result.dart';

part 'practice_result_dao.g.dart';

@DriftAccessor(tables: [PracticeResults])
class PracticeResultDao extends DatabaseAccessor<AppDatabase>
    with _$PracticeResultDaoMixin {
  PracticeResultDao(super.db);

  Future<void> insertResult(PracticeResult result) async {
    await into(practiceResults).insert(
      PracticeResultsCompanion(
        id: Value(result.id),
        questionId: Value(result.questionId),
        direction: Value(result.direction),
        rating: Value(result.rating.dbValue),
        answeredAt: Value(result.answeredAt),
      ),
    );
  }

  Future<List<PracticeResult>> getResultsForQuestion(String questionId) async {
    final rows = await (select(practiceResults)
          ..where((r) => r.questionId.equals(questionId))
          ..orderBy([(r) => OrderingTerm(expression: r.answeredAt, mode: OrderingMode.desc)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<List<PracticeResult>> getResultsForQuestions(List<String> questionIds) async {
    if (questionIds.isEmpty) return [];
    final rows = await (select(practiceResults)
          ..where((r) => r.questionId.isIn(questionIds))
          ..orderBy([(r) => OrderingTerm(expression: r.answeredAt, mode: OrderingMode.desc)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<List<PracticeResult>> getRecentResults({int limit = 20}) async {
    final rows = await (select(practiceResults)
          ..orderBy([(r) => OrderingTerm(expression: r.answeredAt, mode: OrderingMode.desc)])
          ..limit(limit))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<void> deleteAllResults() async {
    await delete(practiceResults).go();
  }

  PracticeResult _fromRow(DbPracticeResult row) => PracticeResult(
        id: row.id,
        questionId: row.questionId,
        direction: row.direction,
        rating: PracticeRatingExt.fromDb(row.rating),
        answeredAt: row.answeredAt,
      );
}
