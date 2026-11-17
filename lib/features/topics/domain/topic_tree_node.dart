import 'topic.dart';

/// A node in the in-memory topic tree, holding children.
class TopicTreeNode {
  final Topic topic;
  final List<TopicTreeNode> children;
  bool isExpanded;

  TopicTreeNode({
    required this.topic,
    List<TopicTreeNode>? children,
    this.isExpanded = false,
  }) : children = children ?? [];

  /// Recursively collect all descendant topic IDs (not including self).
  List<String> descendantIds() {
    final ids = <String>[];
    for (final child in children) {
      ids.add(child.topic.id);
      ids.addAll(child.descendantIds());
    }
    return ids;
  }

  /// Returns true if [candidateAncestorId] is self or an ancestor of self.
  bool hasAncestor(String candidateAncestorId) {
    if (topic.id == candidateAncestorId) return true;
    return false; // caller must traverse the full tree
  }

  /// Collect all topic IDs in the subtree rooted here (including self).
  List<String> subtreeIds() {
    return [topic.id, ...descendantIds()];
  }
}

/// Build a forest (list of root nodes) from a flat list of topics.
List<TopicTreeNode> buildTopicForest(List<Topic> topics) {
  final nodeMap = <String, TopicTreeNode>{};
  for (final t in topics) {
    nodeMap[t.id] = TopicTreeNode(topic: t);
  }

  final roots = <TopicTreeNode>[];
  for (final t in topics) {
    final node = nodeMap[t.id]!;
    if (t.parentId == null) {
      roots.add(node);
    } else {
      final parent = nodeMap[t.parentId];
      if (parent != null) {
        parent.children.add(node);
      } else {
        // Orphaned topic becomes a root
        roots.add(node);
      }
    }
  }
  return roots;
}

/// Returns true if [topicId] is an ancestor of [targetId] in the given forest.
/// Used to validate move operations and prevent circular hierarchies.
bool isAncestorOf(
  List<TopicTreeNode> forest,
  String topicId,
  String targetId,
) {
  TopicTreeNode? findNode(List<TopicTreeNode> nodes, String id) {
    for (final n in nodes) {
      if (n.topic.id == id) return n;
      final found = findNode(n.children, id);
      if (found != null) return found;
    }
    return null;
  }

  final targetNode = findNode(forest, topicId);
  if (targetNode == null) return false;
  return targetNode.subtreeIds().contains(targetId);
}

/// Collect all topics reachable from [rootId] in the forest (including root).
List<String> collectSubtreeIds(List<TopicTreeNode> forest, String rootId) {
  TopicTreeNode? findNode(List<TopicTreeNode> nodes, String id) {
    for (final n in nodes) {
      if (n.topic.id == id) return n;
      final found = findNode(n.children, id);
      if (found != null) return found;
    }
    return null;
  }

  final node = findNode(forest, rootId);
  if (node == null) return [rootId];
  return node.subtreeIds();
}
