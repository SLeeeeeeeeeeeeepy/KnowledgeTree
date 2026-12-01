import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../domain/question.dart';

part 'question_dao.g.dart';

@DriftAccessor(tables: [Questions])
class QuestionDao extends DatabaseAccessor<AppDatabase> with _$QuestionDaoMixin {
  QuestionDao(super.db);

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  Stream<List<Question>> watchQuestionsForTopic(String topicId) {
    return (select(questions)
          ..where((q) => q.topicId.equals(topicId))
          ..orderBy([(q) => OrderingTerm(expression: q.createdAt)]))
        .watch()
        .map((rows) => rows.map(_fromRow).toList());
  }

  Future<List<Question>> getQuestionsForTopics(List<String> topicIds) async {
    if (topicIds.isEmpty) return [];
    final rows = await (select(questions)
          ..where((q) => q.topicId.isIn(topicIds))
          ..orderBy([(q) => OrderingTerm(expression: q.createdAt)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<List<Question>> getQuestionsForTopic(String topicId) async {
    final rows = await (select(questions)
          ..where((q) => q.topicId.equals(topicId))
          ..orderBy([(q) => OrderingTerm(expression: q.createdAt)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<Question?> getQuestionById(String id) async {
    final row = await (select(questions)..where((q) => q.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  Stream<List<Question>> watchAllQuestions() {
    return (select(questions)
          ..orderBy([(q) => OrderingTerm(expression: q.createdAt)]))
        .watch()
        .map((rows) => rows.map(_fromRow).toList());
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<void> insertQuestion(Question question) async {
    await into(questions).insert(_toCompanion(question));
  }

  Future<void> insertQuestions(List<Question> items) {
    if (items.isEmpty) return Future<void>.value();
    return batch((b) {
      b.insertAll(questions, [for (final item in items) _toCompanion(item)]);
    });
  }

  Future<void> updateQuestion(Question question) async {
    await (update(questions)..where((q) => q.id.equals(question.id)))
        .write(_toCompanion(question));
  }

  Future<void> deleteQuestion(String id) async {
    await (delete(questions)..where((q) => q.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Question _fromRow(DbQuestion row) => Question(
        id: row.id,
        topicId: row.topicId,
        type: QuestionTypeExt.fromDb(row.type),
        prompt: row.prompt,
        expectedAnswer: row.expectedAnswer,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  QuestionsCompanion _toCompanion(Question q) => QuestionsCompanion(
        id: Value(q.id),
        topicId: Value(q.topicId),
        type: Value(q.type.dbValue),
        prompt: Value(q.prompt),
        expectedAnswer: Value(q.expectedAnswer),
        createdAt: Value(q.createdAt),
        updatedAt: Value(q.updatedAt),
      );
}
