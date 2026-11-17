import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../data/question_repository.dart';
import '../../domain/question.dart';

final questionRepositoryProvider = Provider<QuestionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return QuestionRepository(db);
});

/// Watch questions for a single topic.
final questionsForTopicProvider =
    StreamProvider.family<List<Question>, String>((ref, topicId) {
  return ref.watch(questionRepositoryProvider).watchQuestionsForTopic(topicId);
});

/// Fetch questions for a list of topic IDs (used for practice scope).
final questionsForTopicsProvider =
    FutureProvider.family<List<Question>, List<String>>((ref, topicIds) async {
  return ref.watch(questionRepositoryProvider).getQuestionsForTopics(topicIds);
});

/// Fetch a single question by ID (for edit mode).
final questionByIdProvider =
    FutureProvider.family<Question?, String>((ref, id) async {
  return ref.watch(questionRepositoryProvider).getQuestionById(id);
});
