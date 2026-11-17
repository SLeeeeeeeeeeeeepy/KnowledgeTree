/// Rating applied to a practice attempt.
enum PracticeRating { again, partial, known }

extension PracticeRatingExt on PracticeRating {
  String get dbValue => switch (this) {
        PracticeRating.again => 'AGAIN',
        PracticeRating.partial => 'PARTIAL',
        PracticeRating.known => 'KNOWN',
      };

  String get displayLabel => switch (this) {
        PracticeRating.again => 'Again',
        PracticeRating.partial => 'Partial',
        PracticeRating.known => 'Known',
      };

  static PracticeRating fromDb(String value) => switch (value) {
        'AGAIN' => PracticeRating.again,
        'PARTIAL' => PracticeRating.partial,
        'KNOWN' => PracticeRating.known,
        _ => throw ArgumentError('Unknown rating: $value'),
      };
}

/// Domain model for a single practice result.
class PracticeResult {
  final String id;
  final String questionId;
  final String? direction; // 'FORWARD' | 'REVERSE' | null
  final PracticeRating rating;
  final DateTime answeredAt;

  const PracticeResult({
    required this.id,
    required this.questionId,
    this.direction,
    required this.rating,
    required this.answeredAt,
  });
}

/// Statistics snapshot for a single question.
class QuestionStats {
  final String questionId;
  final int totalAttempts;
  final PracticeRating? latestRating;
  final DateTime? lastPracticed;

  const QuestionStats({
    required this.questionId,
    required this.totalAttempts,
    this.latestRating,
    this.lastPracticed,
  });

  bool get neverPracticed => totalAttempts == 0;
}
