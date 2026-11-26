import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/sample_data.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_message.dart';
import '../../../practice/domain/practice_result.dart';
import '../../../practice/presentation/providers/practice_providers.dart';
import '../../../questions/presentation/providers/question_providers.dart';
import '../../domain/topic.dart';
import '../providers/topic_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicsAsync = ref.watch(allTopicsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Knowledge Tree'),
        actions: [
          IconButton(
            icon: Icon(
              switch (ref.watch(themeModeProvider)) {
                ThemeMode.dark => Icons.dark_mode_outlined,
                ThemeMode.light => Icons.light_mode_outlined,
                ThemeMode.system => Icons.brightness_auto_outlined,
              },
            ),
            tooltip: 'Toggle Theme',
            onPressed: () => ref.read(themeModeProvider.notifier).toggleTheme(),
          ),
          IconButton(
            icon: const Icon(Icons.account_tree_outlined),
            tooltip: 'Topic Tree',
            onPressed: () => context.pushNamed('tree'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed('settings'),
          ),
        ],
      ),
      body: topicsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorMessage(message: e.toString()),
        data: (topics) {
          final roots = topics.where((t) => t.parentId == null).toList();
          if (roots.isEmpty) {
            return EmptyState(
              icon: Icons.park_outlined,
              title: 'No topics yet',
              subtitle: 'Start by creating your first topic to organise your knowledge.',
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Create Topic'),
                    onPressed: () => context.pushNamed('topicNew'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: const Text('Загрузить тестовые данные'),
                    onPressed: () async {
                      final topicRepo = ref.read(topicRepositoryProvider);
                      final questionRepo = ref.read(questionRepositoryProvider);
                      await SampleDataLoader.loadSampleData(topicRepo, questionRepo);
                    },
                  ),
                ],
              ),
            );
          }
          return CustomScrollView(
            slivers: [
              _RecentActivitySection(),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Root Topics',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
                SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _TopicCard(topic: roots[i]),
                    childCount: roots.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('topicNew'),
        icon: const Icon(Icons.add),
        label: const Text('New Topic'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recent activity section
// ---------------------------------------------------------------------------

class _RecentActivitySection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(_recentResultsProvider);
    return recentAsync.when(
      loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
      error: (_, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
      data: (results) {
        if (results.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

        final known = results.where((r) => r.rating == PracticeRating.known).length;
        final partial = results.where((r) => r.rating == PracticeRating.partial).length;
        final again = results.where((r) => r.rating == PracticeRating.again).length;

        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Practice (last ${results.length} answers)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _StatChip(label: 'Known', count: known, color: Colors.green),
                        const SizedBox(width: 8),
                        _StatChip(label: 'Partial', count: partial, color: Colors.orange),
                        const SizedBox(width: 8),
                        _StatChip(label: 'Again', count: again, color: Colors.red),
                      ],
                    ),
                    if (results.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Last practiced: ${results.first.answeredAt.toLocal().toDateTimeString()}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

final _recentResultsProvider = FutureProvider<List<PracticeResult>>((ref) {
  return ref.watch(practiceResultRepositoryProvider).getRecentResults(limit: 20);
});

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.2),
        child: Text(
          '$count',
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

// ---------------------------------------------------------------------------
// Topic card
// ---------------------------------------------------------------------------

class _TopicCard extends ConsumerWidget {
  const _TopicCard({required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childCount = ref.watch(childTopicsProvider(topic.id)).whenOrNull(
          data: (children) => children.length,
        );
    final questionCount = ref.watch(questionsForTopicProvider(topic.id)).whenOrNull(
          data: (qs) => qs.length,
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            topic.title.isNotEmpty ? topic.title[0].toUpperCase() : '?',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(topic.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            if (childCount != null) '$childCount subtopic${childCount == 1 ? '' : 's'}',
            if (questionCount != null) '$questionCount question${questionCount == 1 ? '' : 's'}',
          ].join(' · '),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.pushNamed('topicDetail', pathParameters: {'id': topic.id}),
      ),
    );
  }
}
