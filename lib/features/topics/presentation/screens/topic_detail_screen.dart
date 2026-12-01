import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../practice/domain/practice_result.dart';
import '../../../practice/domain/practice_session.dart';
import '../../../practice/presentation/providers/practice_providers.dart';
import '../../../practice/presentation/providers/practice_settings_provider.dart';
import '../../../questions/domain/question.dart';
import '../../../questions/presentation/providers/question_providers.dart';
import '../../../questions/presentation/widgets/import_questions_button.dart';
import '../../domain/topic.dart';
import '../providers/topic_providers.dart';
import 'move_topic_dialog.dart';

class TopicDetailScreen extends ConsumerWidget {
  const TopicDetailScreen({super.key, required this.topicId});
  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicAsync = ref.watch(topicByIdProvider(topicId));
    final childrenAsync = ref.watch(childTopicsProvider(topicId));
    final questionsAsync = ref.watch(questionsForTopicProvider(topicId));

    return topicAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: ErrorMessage(message: e.toString())),
      data: (topic) {
        if (topic == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const ErrorMessage(message: 'Topic not found.'),
          );
        }
        return _TopicDetailBody(
          topic: topic,
          childrenAsync: childrenAsync,
          questionsAsync: questionsAsync,
        );
      },
    );
  }
}

class _TopicDetailBody extends ConsumerWidget {
  const _TopicDetailBody({
    required this.topic,
    required this.childrenAsync,
    required this.questionsAsync,
  });

  final Topic topic;
  final AsyncValue<List<Topic>> childrenAsync;
  final AsyncValue<List<Question>> questionsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(topic.title, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<_TopicAction>(
            onSelected: (action) => _handleAction(context, ref, action),
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: _TopicAction.edit,
                child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Edit')),
              ),
              const PopupMenuItem(
                value: _TopicAction.move,
                child: ListTile(leading: Icon(Icons.drive_file_move_outlined), title: Text('Move')),
              ),
              const PopupMenuItem(
                value: _TopicAction.delete,
                child: ListTile(leading: Icon(Icons.delete_outlined), title: Text('Delete')),
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Description
          if (topic.description?.isNotEmpty == true)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(topic.description!),
                  ),
                ),
              ),
            ),

          // Practice buttons
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _PracticeButtons(topicId: topic.id),
            ),
          ),

          // Subtopics
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Subtopics',
              action: TextButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
                onPressed: () =>
                    context.pushNamed('topicNew', queryParameters: {'parentId': topic.id}),
              ),
            ),
          ),
          childrenAsync.when(
            loading: () =>
                const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
            error: (e, _) => SliverToBoxAdapter(child: ErrorMessage(message: e.toString())),
            data: (children) => children.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        'No subtopics yet.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.outline),
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _SubtopicTile(topic: children[i]),
                        childCount: children.length,
                      ),
                    ),
                  ),
          ),

          // Questions
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Questions',
              action: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ImportQuestionsButton(topicId: topic.id),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                    onPressed: () => context.pushNamed(
                      'questionNew',
                      queryParameters: {'topicId': topic.id},
                    ),
                  ),
                ],
              ),
            ),
          ),
          questionsAsync.when(
            loading: () =>
                const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
            error: (e, _) => SliverToBoxAdapter(child: ErrorMessage(message: e.toString())),
            data: (questions) => questions.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      child: Text(
                        'No questions yet. Import a .txt file with one question per line: Question :: Answer.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.outline),
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _QuestionTile(question: questions[i]),
                        childCount: questions.length,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(
      BuildContext context, WidgetRef ref, _TopicAction action) async {
    switch (action) {
      case _TopicAction.edit:
        context.pushNamed('topicEdit', pathParameters: {'id': topic.id});
      case _TopicAction.move:
        await showMoveTopicDialog(context, ref, topicId: topic.id);
      case _TopicAction.delete:
        await _deleteTopic(context, ref);
    }
  }

  Future<void> _deleteTopic(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Topic',
      content:
          'Deleting "${topic.title}" will also delete all its subtopics and all associated questions. This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (confirmed && context.mounted) {
      await ref.read(topicRepositoryProvider).deleteTopic(topic.id);
      if (context.mounted) {
        context.pop();
      }
    }
  }
}

enum _TopicAction { edit, move, delete }

// ---------------------------------------------------------------------------
// Practice buttons
// ---------------------------------------------------------------------------

class _PracticeButtons extends ConsumerStatefulWidget {
  const _PracticeButtons({required this.topicId});
  final String topicId;

  @override
  ConsumerState<_PracticeButtons> createState() => _PracticeButtonsState();
}

class _PracticeButtonsState extends ConsumerState<_PracticeButtons> {
  bool _loading = false;

  Future<void> _startPractice() async {
    final settings = ref.read(practiceSettingsProvider);
    setState(() => _loading = true);
    try {
      await ref.read(practiceSessionProvider.notifier).startSession(
            topicId: widget.topicId,
            scope: settings.scope,
            direction: settings.direction,
          );
      final session = ref.read(practiceSessionProvider);
      if (!mounted) return;
      if (session == null || session.queue.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('No questions found for this scope. Add some questions first.'),
          ),
        );
        return;
      }
      context.pushNamed('practice');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PracticeSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.outlined(
          tooltip: 'Practice settings',
          icon: const Icon(Icons.tune_outlined),
          onPressed: _openSettings,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_outlined),
                  label: const Text('Practice'),
                  onPressed: _startPractice,
                ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Practice settings bottom sheet
// ---------------------------------------------------------------------------

class _PracticeSettingsSheet extends ConsumerWidget {
  const _PracticeSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(practiceSettingsProvider);
    final notifier = ref.read(practiceSettingsProvider.notifier);
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              width: 32,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: colors.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text('Practice Settings',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 20),

          // --- Scope ---
          Text('Question Scope', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          _SettingsRadioTile<PracticeScope>(
            value: PracticeScope.topicAndDescendants,
            groupValue: settings.scope,
            onChanged: notifier.setScope,
            title: 'This topic and all subtopics',
            icon: Icons.account_tree_outlined,
          ),
          const SizedBox(height: 6),
          _SettingsRadioTile<PracticeScope>(
            value: PracticeScope.topicOnly,
            groupValue: settings.scope,
            onChanged: notifier.setScope,
            title: 'This topic only',
            icon: Icons.article_outlined,
          ),
          const SizedBox(height: 20),

          // --- Direction ---
          Text('Card Direction', style: Theme.of(context).textTheme.titleSmall),
          Text(
            'Choose which side of the card is shown first.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colors.outline),
          ),
          const SizedBox(height: 8),
          _SettingsRadioTile<PracticeDirection>(
            value: PracticeDirection.random,
            groupValue: settings.direction,
            onChanged: notifier.setDirection,
            title: 'Random',
            icon: Icons.shuffle,
          ),
          const SizedBox(height: 6),
          _SettingsRadioTile<PracticeDirection>(
            value: PracticeDirection.forward,
            groupValue: settings.direction,
            onChanged: notifier.setDirection,
            title: 'Prompt → Answer',
            icon: Icons.arrow_forward,
          ),
          const SizedBox(height: 6),
          _SettingsRadioTile<PracticeDirection>(
            value: PracticeDirection.reverse,
            groupValue: settings.direction,
            onChanged: notifier.setDirection,
            title: 'Answer → Prompt',
            icon: Icons.arrow_back,
          ),
        ],
      ),
    );
  }
}

class _SettingsRadioTile<T> extends StatelessWidget {
  const _SettingsRadioTile({
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
    required this.icon,
  });

  final T value;
  final T groupValue;
  final ValueChanged<T> onChanged;
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
          color: isSelected
              ? colors.primaryContainer.withValues(alpha: 0.4)
              : colors.surface,
        ),
        child: Row(
          children: [
            Radio<T>(
              value: value,
              groupValue: groupValue,
              onChanged: (v) => onChanged(v as T),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 4),
            Icon(icon,
                color: isSelected ? colors.primary : colors.outline, size: 20),
            const SizedBox(width: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section header
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Subtopic tile
// ---------------------------------------------------------------------------

class _SubtopicTile extends StatelessWidget {
  const _SubtopicTile({required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.folder_outlined),
        title: Text(topic.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: topic.description?.isNotEmpty == true
            ? Text(topic.description!, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            context.pushNamed('topicDetail', pathParameters: {'id': topic.id}),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Question tile
// ---------------------------------------------------------------------------

class _QuestionTile extends ConsumerWidget {
  const _QuestionTile({required this.question});
  final Question question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(questionStatsProvider(question.id));

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: _typeIcon(context),
        title: Text(question.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: statsAsync.whenOrNull(
          data: (stats) => stats.neverPracticed
              ? Text(
                  'Never practiced',
                  style: TextStyle(color: Theme.of(context).colorScheme.outline),
                )
              : Row(
                  children: [
                    _RatingBadge(rating: stats.latestRating!),
                    const SizedBox(width: 8),
                    Text(
                      '${stats.totalAttempts} attempt${stats.totalAttempts == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
        ),
        trailing: PopupMenuButton<_QuestionAction>(
          onSelected: (action) => _handleAction(context, ref, action),
          itemBuilder: (ctx) => [
            const PopupMenuItem(
              value: _QuestionAction.edit,
              child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Edit')),
            ),
            const PopupMenuItem(
              value: _QuestionAction.delete,
              child: ListTile(leading: Icon(Icons.delete_outlined), title: Text('Delete')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeIcon(BuildContext context) {
    return Icon(
      Icons.swap_horiz,
      color: Theme.of(context).colorScheme.primary,
    );
  }

  Future<void> _handleAction(
      BuildContext context, WidgetRef ref, _QuestionAction action) async {
    switch (action) {
      case _QuestionAction.edit:
        context.pushNamed('questionEdit', pathParameters: {'id': question.id});
      case _QuestionAction.delete:
        final confirmed = await showConfirmDialog(
          context,
          title: 'Delete Question',
          content: 'This question and its practice history will be permanently deleted.',
          confirmLabel: 'Delete',
        );
        if (confirmed) {
          await ref.read(questionRepositoryProvider).deleteQuestion(question.id);
        }
    }
  }
}

enum _QuestionAction { edit, delete }

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});
  final PracticeRating rating;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (rating) {
      PracticeRating.known => ('Known', Colors.green),
      PracticeRating.partial => ('Partial', Colors.orange),
      PracticeRating.again => ('Again', Colors.red),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
