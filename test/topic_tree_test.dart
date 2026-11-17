import 'package:flutter_test/flutter_test.dart';
import 'package:knowledge_tree/features/topics/domain/topic.dart';
import 'package:knowledge_tree/features/topics/domain/topic_tree_node.dart';

Topic _topic(String id, {String? parentId, String title = ''}) => Topic(
      id: id,
      parentId: parentId,
      title: title.isNotEmpty ? title : 'Topic $id',
      createdAt: DateTime(2024),
      updatedAt: DateTime(2024),
    );

void main() {
  group('buildTopicForest', () {
    test('returns empty list for empty input', () {
      final forest = buildTopicForest([]);
      expect(forest, isEmpty);
    });

    test('creates single root when no parentId', () {
      final topics = [_topic('1')];
      final forest = buildTopicForest(topics);
      expect(forest.length, 1);
      expect(forest.first.topic.id, '1');
    });

    test('nests children under parent', () {
      final topics = [
        _topic('1'),
        _topic('2', parentId: '1'),
        _topic('3', parentId: '1'),
      ];
      final forest = buildTopicForest(topics);
      expect(forest.length, 1);
      expect(forest.first.children.length, 2);
    });

    test('handles multiple roots', () {
      final topics = [_topic('1'), _topic('2')];
      final forest = buildTopicForest(topics);
      expect(forest.length, 2);
    });

    test('handles three levels of nesting', () {
      final topics = [
        _topic('1'),
        _topic('2', parentId: '1'),
        _topic('3', parentId: '2'),
      ];
      final forest = buildTopicForest(topics);
      expect(forest.length, 1);
      expect(forest.first.children.length, 1);
      expect(forest.first.children.first.children.length, 1);
      expect(forest.first.children.first.children.first.topic.id, '3');
    });

    test('orphaned topic becomes root', () {
      final topics = [
        _topic('2', parentId: 'nonexistent'),
      ];
      final forest = buildTopicForest(topics);
      expect(forest.length, 1);
      expect(forest.first.topic.id, '2');
    });
  });

  group('subtreeIds', () {
    test('single node returns just self', () {
      final node = TopicTreeNode(topic: _topic('1'));
      expect(node.subtreeIds(), ['1']);
    });

    test('includes all descendants', () {
      final child = TopicTreeNode(
        topic: _topic('2'),
        children: [TopicTreeNode(topic: _topic('3'))],
      );
      final root = TopicTreeNode(topic: _topic('1'), children: [child]);
      expect(root.subtreeIds(), containsAll(['1', '2', '3']));
      expect(root.subtreeIds().length, 3);
    });
  });

  group('isAncestorOf', () {
    late List<TopicTreeNode> forest;

    setUp(() {
      final topics = [
        _topic('1'),
        _topic('2', parentId: '1'),
        _topic('3', parentId: '2'),
        _topic('4'),
      ];
      forest = buildTopicForest(topics);
    });

    test('parent is ancestor of child', () {
      expect(isAncestorOf(forest, '1', '2'), isTrue);
    });

    test('grandparent is ancestor of grandchild', () {
      expect(isAncestorOf(forest, '1', '3'), isTrue);
    });

    test('child is not ancestor of parent', () {
      expect(isAncestorOf(forest, '2', '1'), isFalse);
    });

    test('sibling is not ancestor', () {
      expect(isAncestorOf(forest, '4', '1'), isFalse);
    });

    test('self is its own ancestor', () {
      // subtreeIds includes self, so moving to self is circular
      expect(isAncestorOf(forest, '1', '1'), isTrue);
    });
  });

  group('collectSubtreeIds', () {
    test('collects all descendants', () {
      final topics = [
        _topic('1'),
        _topic('2', parentId: '1'),
        _topic('3', parentId: '2'),
        _topic('4'), // different tree
      ];
      final forest = buildTopicForest(topics);
      final ids = collectSubtreeIds(forest, '1');
      expect(ids, containsAll(['1', '2', '3']));
      expect(ids, isNot(contains('4')));
    });

    test('returns only self when no children', () {
      final topics = [_topic('1')];
      final forest = buildTopicForest(topics);
      final ids = collectSubtreeIds(forest, '1');
      expect(ids, ['1']);
    });
  });
}
