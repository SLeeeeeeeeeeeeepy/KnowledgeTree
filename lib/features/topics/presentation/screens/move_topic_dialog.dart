import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/topic.dart';
import '../../domain/topic_tree_node.dart';
import '../providers/topic_providers.dart';

/// Shows a dialog letting the user pick a new parent for [topicId].
Future<void> showMoveTopicDialog(
  BuildContext context,
  WidgetRef ref, {
  required String topicId,
}) async {
  final allTopicsAsync = ref.read(allTopicsProvider);
  final List<Topic> allTopics = allTopicsAsync.valueOrNull ?? [];
  final forest = buildTopicForest(allTopics);

  // Collect IDs that cannot be selected (self + descendants)
  final forbidden = collectSubtreeIds(forest, topicId).toSet();

  final available = allTopics.where((t) => !forbidden.contains(t.id)).toList();

  String? selectedParentId = allTopics
      .firstWhere((t) => t.id == topicId, orElse: () => allTopics.first)
      .parentId;

  final result = await showDialog<_MoveResult>(
    context: context,
    builder: (ctx) => _MoveTopicDialog(
      available: available,
      initialParentId: selectedParentId,
    ),
  );

  if (result != null) {
    try {
      await ref.read(topicRepositoryProvider).moveTopic(topicId, result.newParentId);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }
}

class _MoveResult {
  const _MoveResult(this.newParentId);
  final String? newParentId;
}

class _MoveTopicDialog extends StatefulWidget {
  const _MoveTopicDialog({required this.available, this.initialParentId});

  final List<Topic> available;
  final String? initialParentId;

  @override
  State<_MoveTopicDialog> createState() => _MoveTopicDialogState();
}

class _MoveTopicDialogState extends State<_MoveTopicDialog> {
  String? _selectedId; // null = make root

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialParentId;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Move Topic'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select new parent (or make a root topic):'),
            const SizedBox(height: 8),
            RadioListTile<String?>(
              title: const Text('— No parent (root topic)'),
              value: null,
              groupValue: _selectedId,
              onChanged: (v) => setState(() => _selectedId = v),
              dense: true,
            ),
            const Divider(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.available.length,
                itemBuilder: (ctx, i) {
                  final t = widget.available[i];
                  return RadioListTile<String?>(
                    title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    value: t.id,
                    groupValue: _selectedId,
                    onChanged: (v) => setState(() => _selectedId = v),
                    dense: true,
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_MoveResult(_selectedId)),
          child: const Text('Move'),
        ),
      ],
    );
  }
}
