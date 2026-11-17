import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../domain/topic_tree_node.dart';
import '../providers/topic_providers.dart';

class TopicTreeScreen extends ConsumerWidget {
  const TopicTreeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forestValue = ref.watch(topicForestProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Topic Tree')),
      body: switch (forestValue) {
        AsyncLoading() => const Center(child: CircularProgressIndicator()),
        AsyncError(:final error) => ErrorMessage(message: error.toString()),
        AsyncData(:final value) => value.isEmpty
            ? EmptyState(
                icon: Icons.park_outlined,
                title: 'No topics yet',
                subtitle: 'Create your first topic from the home screen.',
              )
            : _ForestView(nodes: value),
        _ => const SizedBox.shrink(),
      },
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('topicNew'),
        icon: const Icon(Icons.add),
        label: const Text('New Topic'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Forest view (list of root nodes)
// ---------------------------------------------------------------------------

class _ForestView extends StatefulWidget {
  const _ForestView({required this.nodes});
  final List<TopicTreeNode> nodes;

  @override
  State<_ForestView> createState() => _ForestViewState();
}

class _ForestViewState extends State<_ForestView> {
  // Expansion state tracked locally by topic ID
  final Set<String> _expanded = {};

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
      children: widget.nodes
          .map((n) => _TopicNodeTile(
                node: n,
                depth: 0,
                expanded: _expanded,
                onToggle: (id) => setState(() {
                  if (_expanded.contains(id)) {
                    _expanded.remove(id);
                  } else {
                    _expanded.add(id);
                  }
                }),
              ))
          .toList(),
    );
  }
}

class _TopicNodeTile extends StatelessWidget {
  const _TopicNodeTile({
    required this.node,
    required this.depth,
    required this.expanded,
    required this.onToggle,
  });

  final TopicTreeNode node;
  final int depth;
  final Set<String> expanded;
  final void Function(String id) onToggle;

  @override
  Widget build(BuildContext context) {
    final isExpanded = expanded.contains(node.topic.id);
    final hasChildren = node.children.isNotEmpty;
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.pushNamed(
            'topicDetail',
            pathParameters: {'id': node.topic.id},
          ),
          child: Padding(
            padding: EdgeInsets.only(left: depth * 20.0, right: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: hasChildren
                      ? IconButton(
                          icon: Icon(
                            isExpanded ? Icons.expand_more : Icons.chevron_right,
                            size: 20,
                          ),
                          onPressed: () => onToggle(node.topic.id),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 4),
                Icon(
                  hasChildren ? Icons.folder_outlined : Icons.article_outlined,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    node.topic.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                Text(
                  '${node.children.length} sub',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: colors.outline),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
        if (isExpanded && hasChildren)
          ...node.children.map(
            (child) => _TopicNodeTile(
              node: child,
              depth: depth + 1,
              expanded: expanded,
              onToggle: onToggle,
            ),
          ),
        const Divider(height: 1, indent: 56),
      ],
    );
  }
}
