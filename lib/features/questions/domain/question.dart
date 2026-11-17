/// The type of a practice question.
enum QuestionType { bidirectional, openEnded }

/// The practice direction for bidirectional questions.
enum PracticeDirection { forward, reverse, random }

extension QuestionTypeExt on QuestionType {
  String get dbValue => switch (this) {
        QuestionType.bidirectional => 'BIDIRECTIONAL',
        QuestionType.openEnded => 'OPEN_ENDED',
      };

  String get displayName => switch (this) {
        QuestionType.bidirectional => 'Bidirectional Card',
        QuestionType.openEnded => 'Open-Ended Question',
      };

  static QuestionType fromDb(String value) => switch (value) {
        'BIDIRECTIONAL' => QuestionType.bidirectional,
        'OPEN_ENDED' => QuestionType.openEnded,
        _ => throw ArgumentError('Unknown question type: $value'),
      };
}

/// Domain model for a Question.
class Question {
  final String id;
  final String topicId;
  final QuestionType type;
  final String prompt;
  final String expectedAnswer;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Question({
    required this.id,
    required this.topicId,
    required this.type,
    required this.prompt,
    required this.expectedAnswer,
    required this.createdAt,
    required this.updatedAt,
  });

  Question copyWith({
    String? id,
    String? topicId,
    QuestionType? type,
    String? prompt,
    String? expectedAnswer,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Question(
      id: id ?? this.id,
      topicId: topicId ?? this.topicId,
      type: type ?? this.type,
      prompt: prompt ?? this.prompt,
      expectedAnswer: expectedAnswer ?? this.expectedAnswer,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Question && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
