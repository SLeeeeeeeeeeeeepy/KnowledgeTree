import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../domain/topic.dart';

part 'topic_dao.g.dart';

@DriftAccessor(tables: [Topics])
class TopicDao extends DatabaseAccessor<AppDatabase> with _$TopicDaoMixin {
  TopicDao(super.db);

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  Stream<List<Topic>> watchAllTopics() {
    return (select(topics)..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).watch().map(
          (rows) => rows.map(_fromRow).toList(),
        );
  }

  Future<List<Topic>> getAllTopics() async {
    final rows = await (select(topics)
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  Future<Topic?> getTopicById(String id) async {
    final row = await (select(topics)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  Future<List<Topic>> getChildTopics(String parentId) async {
    final rows = await (select(topics)..where((t) => t.parentId.equals(parentId))).get();
    return rows.map(_fromRow).toList();
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<void> insertTopic(Topic topic) async {
    await into(topics).insert(_toCompanion(topic));
  }

  Future<void> updateTopic(Topic topic) async {
    await (update(topics)..where((t) => t.id.equals(topic.id)))
        .write(_toCompanion(topic));
  }

  Future<void> deleteTopic(String id) async {
    await (delete(topics)..where((t) => t.id.equals(id))).go();
  }

  /// Move a topic to a new parent (null = root).
  Future<void> moveTopic(String id, String? newParentId) async {
    final now = DateTime.now().toUtc();
    await (update(topics)..where((t) => t.id.equals(id))).write(
      TopicsCompanion(
        parentId: Value(newParentId),
        updatedAt: Value(now),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Topic _fromRow(DbTopic row) => Topic(
        id: row.id,
        parentId: row.parentId,
        title: row.title,
        description: row.description,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  TopicsCompanion _toCompanion(Topic t) => TopicsCompanion(
        id: Value(t.id),
        parentId: Value(t.parentId),
        title: Value(t.title),
        description: Value(t.description),
        createdAt: Value(t.createdAt),
        updatedAt: Value(t.updatedAt),
      );
}
