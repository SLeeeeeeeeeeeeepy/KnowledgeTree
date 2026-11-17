import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/topic.dart';
import '../domain/topic_tree_node.dart';
import 'topic_dao.dart';

class TopicRepository {
  TopicRepository(AppDatabase db) : _dao = TopicDao(db);

  final TopicDao _dao;

  static const _uuid = Uuid();

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  Stream<List<Topic>> watchAllTopics() => _dao.watchAllTopics();

  Future<List<Topic>> getAllTopics() => _dao.getAllTopics();

  Future<Topic?> getTopicById(String id) => _dao.getTopicById(id);

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<Topic> createTopic({
    String? parentId,
    required String title,
    String? description,
  }) async {
    final now = DateTime.now().toUtc();
    final topic = Topic(
      id: _uuid.v4(),
      parentId: parentId,
      title: title.trim(),
      description: description?.trim().isNotEmpty == true ? description!.trim() : null,
      createdAt: now,
      updatedAt: now,
    );
    await _dao.insertTopic(topic);
    return topic;
  }

  Future<void> updateTopic(Topic topic) async {
    final updated = topic.copyWith(updatedAt: DateTime.now().toUtc());
    await _dao.updateTopic(updated);
  }

  /// Delete a topic and all its descendants (cascade handled by FK in DB).
  Future<void> deleteTopic(String id) async {
    // Collect all descendant IDs first, then delete from deepest to root
    // to satisfy FK constraints (or rely on cascade).
    await _dao.deleteTopic(id);
  }

  /// Move [topicId] to [newParentId]. Validates against circular hierarchy.
  /// Throws [ArgumentError] if the move would create a cycle.
  Future<void> moveTopic(String topicId, String? newParentId) async {
    if (newParentId != null) {
      // Check that newParentId is not a descendant of topicId
      final allTopics = await _dao.getAllTopics();
      final forest = buildTopicForest(allTopics);
      if (isAncestorOf(forest, topicId, newParentId)) {
        throw ArgumentError(
          'Cannot move a topic into one of its own descendants.',
        );
      }
      if (newParentId == topicId) {
        throw ArgumentError('Cannot move a topic into itself.');
      }
    }
    await _dao.moveTopic(topicId, newParentId);
  }

  // ---------------------------------------------------------------------------
  // Tree helpers
  // ---------------------------------------------------------------------------

  Future<List<String>> getSubtreeIds(String rootId) async {
    final allTopics = await _dao.getAllTopics();
    final forest = buildTopicForest(allTopics);
    return collectSubtreeIds(forest, rootId);
  }
}
