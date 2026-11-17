import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:knowledge_tree/core/database/database_provider.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';
import 'package:knowledge_tree/features/questions/presentation/providers/question_providers.dart';
import 'package:knowledge_tree/features/topics/presentation/providers/topic_providers.dart';
import 'package:knowledge_tree/features/practice/data/practice_result_repository.dart';
import 'package:knowledge_tree/features/practice/domain/practice_result.dart';
import 'package:knowledge_tree/features/practice/domain/practice_session.dart';

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

final practiceResultRepositoryProvider = Provider<PracticeResultRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return PracticeResultRepository(db);
});

// ---------------------------------------------------------------------------
// Stats
// ---------------------------------------------------------------------------

final questionStatsProvider =
    FutureProvider.family<QuestionStats, String>((ref, questionId) {
  return ref.watch(practiceResultRepositoryProvider).getStatsForQuestion(questionId);
});

// ---------------------------------------------------------------------------
// Session notifier
// ---------------------------------------------------------------------------

class PracticeSessionNotifier extends StateNotifier<PracticeSession?> {
  PracticeSessionNotifier(this._ref) : super(null);

  final Ref _ref;

  Future<void> startSession({
    required String topicId,
    required PracticeScope scope,
    required PracticeDirection direction,
    List<PracticeItem>? overrideQueue, // for retry sessions
  }) async {
    List<Question> questions;
    if (overrideQueue != null) {
      // Retry: use pre-built queue
      final session = PracticeSession(
        queue: List.of(overrideQueue)..shuffle(),
        ratings: {},
        currentIndex: 0,
        isRevealed: false,
      );
      state = session;
      return;
    }

    final repo = _ref.read(topicRepositoryProvider);
    final questionRepo = _ref.read(questionRepositoryProvider);

    if (scope == PracticeScope.topicAndDescendants) {
      final ids = await repo.getSubtreeIds(topicId);
      questions = await questionRepo.getQuestionsForTopics(ids);
    } else {
      questions = await questionRepo.getQuestionsForTopic(topicId);
    }

    if (questions.isEmpty) {
      state = PracticeSession(
        queue: [],
        ratings: {},
        currentIndex: 0,
        isRevealed: false,
      );
      return;
    }

    state = PracticeSession.create(questions: questions, direction: direction);
  }

  void reveal() {
    final s = state;
    if (s == null || s.isFinished) return;
    state = s.copyWith(isRevealed: true);
  }

  Future<void> rate(PracticeRating rating) async {
    final s = state;
    if (s == null || s.isFinished || !s.isRevealed) return;

    final item = s.current;
    await _ref.read(practiceResultRepositoryProvider).saveResult(
          questionId: item.question.id,
          direction: item.direction,
          rating: rating,
        );

    final newRatings = Map<int, PracticeRating>.from(s.ratings);
    newRatings[s.currentIndex] = rating;

    state = s.copyWith(
      ratings: newRatings,
      currentIndex: s.currentIndex + 1,
      isRevealed: false,
    );
  }

  void clear() => state = null;
}

final practiceSessionProvider =
    StateNotifierProvider<PracticeSessionNotifier, PracticeSession?>((ref) {
  return PracticeSessionNotifier(ref);
});
