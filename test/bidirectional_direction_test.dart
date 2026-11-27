import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/features/practice/domain/practice_result.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';

void main() {
  group('PracticeRating', () {
    test('dbValue round-trips correctly', () {
      for (final rating in PracticeRating.values) {
        final db = rating.dbValue;
        final fromDb = PracticeRatingExt.fromDb(db);
        expect(fromDb, rating);
      }
    });

    test('displayLabel is non-empty for all values', () {
      for (final rating in PracticeRating.values) {
        expect(rating.displayLabel, isNotEmpty);
      }
    });

    test('throws ArgumentError for unknown DB value', () {
      expect(() => PracticeRatingExt.fromDb('INVALID'), throwsArgumentError);
    });
  });

  group('QuestionType', () {
    test('dbValue round-trips correctly', () {
      for (final type in QuestionType.values) {
        final db = type.dbValue;
        final fromDb = QuestionTypeExt.fromDb(db);
        expect(fromDb, type);
      }
    });

    test('throws ArgumentError for unknown DB value', () {
      expect(() => QuestionTypeExt.fromDb('UNKNOWN'), throwsArgumentError);
    });

    test('legacy OPEN_ENDED rows are read as bidirectional cards', () {
      expect(QuestionTypeExt.fromDb('OPEN_ENDED'), QuestionType.bidirectional);
    });
  });

  group('PracticeResult', () {
    test('can represent a FORWARD bidirectional result', () {
      final result = PracticeResult(
        id: 'r1',
        questionId: 'q1',
        direction: 'FORWARD',
        rating: PracticeRating.known,
        answeredAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(result.direction, 'FORWARD');
      expect(result.rating, PracticeRating.known);
    });

    test('can represent a REVERSE bidirectional result', () {
      final result = PracticeResult(
        id: 'r2',
        questionId: 'q1',
        direction: 'REVERSE',
        rating: PracticeRating.again,
        answeredAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(result.direction, 'REVERSE');
      expect(result.rating, PracticeRating.again);
    });

    test('direction may be null on a stored result', () {
      final result = PracticeResult(
        id: 'r3',
        questionId: 'q2',
        direction: null,
        rating: PracticeRating.partial,
        answeredAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(result.direction, isNull);
    });
  });

  group('QuestionStats', () {
    test('neverPracticed is true when totalAttempts is 0', () {
      const stats = QuestionStats(questionId: 'q1', totalAttempts: 0);
      expect(stats.neverPracticed, isTrue);
    });

    test('neverPracticed is false when totalAttempts > 0', () {
      const stats = QuestionStats(
        questionId: 'q1',
        totalAttempts: 3,
        latestRating: PracticeRating.known,
      );
      expect(stats.neverPracticed, isFalse);
    });
  });
}
