import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/domain/topic_tree_node.dart';
import 'package:knowledge_tree/features/questions/domain/question.dart';

Topic _topic(String id, {String? parentId}) => Topic(
      id: id,
      parentId: parentId,
      title: 'Topic $id',
      createdAt: DateTime(2024),
      updatedAt: DateTime(2024),
    );

Question _q(String id, String topicId) => Question(
      id: id,
      topicId: topicId,
      type: QuestionType.bidirectional,
      prompt: 'Q $id',
      expectedAnswer: 'A $id',
      createdAt: DateTime(2024),
      updatedAt: DateTime(2024),
    );

void main() {
  group('Question scope selection', () {
    // Tree:  root(1) → child(2) → grandchild(3)
    //                → child(4)
    //        root(5)  (different tree)

    late List<Topic> allTopics;
    late List<Question> allQuestions;

    setUp(() {
      allTopics = [
        _topic('1'),
        _topic('2', parentId: '1'),
        _topic('3', parentId: '2'),
        _topic('4', parentId: '1'),
        _topic('5'),
      ];
      allQuestions = [
        _q('q1', '1'), // on root
        _q('q2', '2'), // on child
        _q('q3', '3'), // on grandchild
        _q('q4', '4'), // on child4
        _q('q5', '5'), // on separate root
      ];
    });

    test('topicOnly scope returns only questions for that topic', () {
      // Simulate topicOnly: only topicId '1'
      final topicOnlyIds = ['1'];
      final questions = allQuestions
          .where((q) => topicOnlyIds.contains(q.topicId))
          .toList();
      expect(questions.length, 1);
      expect(questions.first.id, 'q1');
    });

    test('subtree scope returns questions from all descendants', () {
      final forest = buildTopicForest(allTopics);
      final subtreeIds = collectSubtreeIds(forest, '1');
      expect(subtreeIds, containsAll(['1', '2', '3', '4']));
      expect(subtreeIds, isNot(contains('5')));

      final questions = allQuestions
          .where((q) => subtreeIds.contains(q.topicId))
          .toList();
      expect(questions.length, 4);
      final ids = questions.map((q) => q.id).toSet();
      expect(ids, containsAll(['q1', 'q2', 'q3', 'q4']));
      expect(ids, isNot(contains('q5')));
    });

    test('empty topic has no questions', () {
      final newTopics = [...allTopics, _topic('99')];
      final forest2 = buildTopicForest(newTopics);
      final subtreeIds = collectSubtreeIds(forest2, '99');
      final questions = allQuestions
          .where((q) => subtreeIds.contains(q.topicId))
          .toList();
      expect(questions, isEmpty);
    });

    test('moving topic to new parent changes subtree membership', () {
      // Before move: topic 4 is under topic 1
      final forest = buildTopicForest(allTopics);
      final subtreeOf1 = collectSubtreeIds(forest, '1');
      expect(subtreeOf1, contains('4'));

      // After simulated move of topic 4 to topic 5
      final movedTopics = allTopics.map((t) {
        if (t.id == '4') return _topic('4', parentId: '5');
        return t;
      }).toList();
      final movedForest = buildTopicForest(movedTopics);
      final newSubtreeOf1 = collectSubtreeIds(movedForest, '1');
      expect(newSubtreeOf1, isNot(contains('4')));

      final newSubtreeOf5 = collectSubtreeIds(movedForest, '5');
      expect(newSubtreeOf5, contains('4'));
    });
  });
}
