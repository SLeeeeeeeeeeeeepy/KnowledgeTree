import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/features/practice/domain/practice_result.dart';
import 'package:knowledge_tree/features/practice/domain/practice_session.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';

Question _q(String id, {QuestionType type = QuestionType.bidirectional}) => Question(
      id: id,
      topicId: 'topic1',
      type: type,
      prompt: 'Prompt $id',
      expectedAnswer: 'Answer $id',
      createdAt: DateTime(2024),
      updatedAt: DateTime(2024),
    );

void main() {
  group('PracticeSession.create', () {
    test('creates session with correct queue size', () {
      final questions = [_q('1'), _q('2'), _q('3')];
      final session = PracticeSession.create(
        questions: questions,
        direction: PracticeDirection.forward,
        shuffle: false,
      );
      expect(session.queue.length, 3);
      expect(session.currentIndex, 0);
      expect(session.isRevealed, isFalse);
    });

    test('no duplicates in queue', () {
      final questions = List.generate(10, (i) => _q('$i'));
      final session = PracticeSession.create(
        questions: questions,
        direction: PracticeDirection.random,
      );
      final ids = session.queue.map((i) => i.question.id).toSet();
      expect(ids.length, 10);
    });

    test('forward direction sets FORWARD on bidirectional', () {
      final session = PracticeSession.create(
        questions: [_q('1', type: QuestionType.bidirectional)],
        direction: PracticeDirection.forward,
        shuffle: false,
      );
      expect(session.queue.first.direction, 'FORWARD');
    });

    test('reverse direction sets REVERSE on bidirectional', () {
      final session = PracticeSession.create(
        questions: [_q('1', type: QuestionType.bidirectional)],
        direction: PracticeDirection.reverse,
        shuffle: false,
      );
      expect(session.queue.first.direction, 'REVERSE');
    });

    test('open-ended questions have null direction regardless', () {
      final session = PracticeSession.create(
        questions: [_q('1', type: QuestionType.openEnded)],
        direction: PracticeDirection.forward,
        shuffle: false,
      );
      expect(session.queue.first.direction, isNull);
    });

    test('open-ended questions have null direction with reverse setting', () {
      final session = PracticeSession.create(
        questions: [_q('1', type: QuestionType.openEnded)],
        direction: PracticeDirection.reverse,
        shuffle: false,
      );
      expect(session.queue.first.direction, isNull);
    });
  });

  group('PracticeSession state', () {
    late PracticeSession session;

    setUp(() {
      session = PracticeSession.create(
        questions: [_q('1'), _q('2'), _q('3')],
        direction: PracticeDirection.forward,
        shuffle: false,
      );
    });

    test('isFinished is false at start', () {
      expect(session.isFinished, isFalse);
    });

    test('rating counts are zero at start', () {
      expect(session.knownCount, 0);
      expect(session.partialCount, 0);
      expect(session.againCount, 0);
    });

    test('advancing index reflects progress', () {
      final updated = session.copyWith(
        ratings: {0: PracticeRating.known},
        currentIndex: 1,
      );
      expect(updated.knownCount, 1);
      expect(updated.currentIndex, 1);
    });

    test('isFinished when currentIndex equals queue length', () {
      final finished = session.copyWith(
        currentIndex: session.queue.length,
        ratings: {0: PracticeRating.known, 1: PracticeRating.partial, 2: PracticeRating.again},
      );
      expect(finished.isFinished, isTrue);
    });

    test('retryItems contains AGAIN and PARTIAL rated items', () {
      final finished = session.copyWith(
        currentIndex: 3,
        ratings: {
          0: PracticeRating.known,
          1: PracticeRating.partial,
          2: PracticeRating.again,
        },
      );
      expect(finished.retryItems.length, 2);
      final retryIds = finished.retryItems.map((i) => i.question.id).toSet();
      // indices 1 and 2 map to queue[1] and queue[2]
      expect(retryIds.length, 2);
    });

    test('retryItems is empty when all KNOWN', () {
      final finished = session.copyWith(
        currentIndex: 3,
        ratings: {
          0: PracticeRating.known,
          1: PracticeRating.known,
          2: PracticeRating.known,
        },
      );
      expect(finished.retryItems, isEmpty);
    });
  });

  group('Bidirectional direction handling', () {
    test('random direction assigns either FORWARD or REVERSE', () {
      const iterations = 100;
      final directions = <String>{};
      for (int i = 0; i < iterations; i++) {
        final session = PracticeSession.create(
          questions: [_q('1', type: QuestionType.bidirectional)],
          direction: PracticeDirection.random,
          shuffle: false,
        );
        directions.add(session.queue.first.direction!);
      }
      // With 100 iterations, both directions should appear
      expect(directions, containsAll(['FORWARD', 'REVERSE']));
    });
  });
}
