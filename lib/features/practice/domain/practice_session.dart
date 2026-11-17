import 'dart:math';

import '../../questions/domain/question.dart';
import 'practice_result.dart';

/// Scope of questions to include in a session.
enum PracticeScope { topicOnly, topicAndDescendants }

/// A single item in the practice queue.
class PracticeItem {
  final Question question;
  /// null for open-ended, 'FORWARD' or 'REVERSE' for bidirectional
  final String? direction;

  const PracticeItem({required this.question, this.direction});
}

/// The in-progress or completed practice session state.
class PracticeSession {
  final List<PracticeItem> queue;
  final Map<int, PracticeRating> ratings; // index → rating
  final int currentIndex;
  final bool isRevealed;

  const PracticeSession({
    required this.queue,
    required this.ratings,
    required this.currentIndex,
    required this.isRevealed,
  });

  PracticeItem get current => queue[currentIndex];

  bool get isFinished => currentIndex >= queue.length;

  int get totalCount => queue.length;
  int get knownCount => ratings.values.where((r) => r == PracticeRating.known).length;
  int get partialCount => ratings.values.where((r) => r == PracticeRating.partial).length;
  int get againCount => ratings.values.where((r) => r == PracticeRating.again).length;

  PracticeSession copyWith({
    List<PracticeItem>? queue,
    Map<int, PracticeRating>? ratings,
    int? currentIndex,
    bool? isRevealed,
  }) {
    return PracticeSession(
      queue: queue ?? this.queue,
      ratings: ratings ?? this.ratings,
      currentIndex: currentIndex ?? this.currentIndex,
      isRevealed: isRevealed ?? this.isRevealed,
    );
  }

  /// Returns items rated AGAIN or PARTIAL for retry.
  List<PracticeItem> get retryItems {
    final result = <PracticeItem>[];
    for (final entry in ratings.entries) {
      if (entry.value == PracticeRating.again || entry.value == PracticeRating.partial) {
        result.add(queue[entry.key]);
      }
    }
    return result;
  }

  static PracticeSession create({
    required List<Question> questions,
    required PracticeDirection direction,
    bool shuffle = true,
  }) {
    final items = _buildItems(questions, direction);
    final queue = shuffle ? (List.of(items)..shuffle(Random())) : items;
    return PracticeSession(
      queue: queue,
      ratings: {},
      currentIndex: 0,
      isRevealed: false,
    );
  }

  static List<PracticeItem> _buildItems(
    List<Question> questions,
    PracticeDirection direction,
  ) {
    final rng = Random();
    return questions.map((q) {
      if (q.type == QuestionType.openEnded) {
        return PracticeItem(question: q, direction: null);
      }
      // Bidirectional
      final resolvedDir = switch (direction) {
        PracticeDirection.forward => 'FORWARD',
        PracticeDirection.reverse => 'REVERSE',
        PracticeDirection.random => rng.nextBool() ? 'FORWARD' : 'REVERSE',
      };
      return PracticeItem(question: q, direction: resolvedDir);
    }).toList();
  }
}
