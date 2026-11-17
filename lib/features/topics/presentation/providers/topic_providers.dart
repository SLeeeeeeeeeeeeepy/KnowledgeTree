import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../data/topic_repository.dart';
import '../../domain/topic.dart';
import '../../domain/topic_tree_node.dart';

// ---------------------------------------------------------------------------
// Repository provider
// ---------------------------------------------------------------------------

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return TopicRepository(db);
});

// ---------------------------------------------------------------------------
// Stream providers
// ---------------------------------------------------------------------------

final allTopicsProvider = StreamProvider<List<Topic>>((ref) {
  return ref.watch(topicRepositoryProvider).watchAllTopics();
});

/// Provides the forest (tree structure) built from all topics.
final topicForestProvider = Provider<AsyncValue<List<TopicTreeNode>>>((ref) {
  return ref.watch(allTopicsProvider).whenData(buildTopicForest);
});

/// Provides a single topic by ID.
final topicByIdProvider = FutureProvider.family<Topic?, String>((ref, id) async {
  return ref.watch(topicRepositoryProvider).getTopicById(id);
});

/// Provides direct child topics of a given parent.
final childTopicsProvider = Provider.family<AsyncValue<List<Topic>>, String>((ref, parentId) {
  return ref.watch(allTopicsProvider).whenData(
        (all) => all.where((t) => t.parentId == parentId).toList(),
      );
});
