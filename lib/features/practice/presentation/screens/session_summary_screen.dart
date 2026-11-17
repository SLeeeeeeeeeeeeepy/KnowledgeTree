import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/practice_session.dart';
import '../../../questions/domain/question.dart';
import '../providers/practice_providers.dart';

class SessionSummaryScreen extends ConsumerWidget {
  const SessionSummaryScreen({super.key, required this.topicId});
  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(practiceSessionProvider);

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Session Summary')),
        body: const Center(child: Text('No session data available.')),
      );
    }

    final hasRetry = session.retryItems.isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context, ref);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Session Complete'),
          automaticallyImplyLeading: false,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Trophy icon
              const Icon(Icons.emoji_events_outlined, size: 72, color: Colors.amber),
              const SizedBox(height: 16),
              Text(
                'Great work!',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'You reviewed ${session.totalCount} question${session.totalCount == 1 ? '' : 's'}.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Stats cards
              _StatRow(
                items: [
                  _StatItem(
                    label: 'Known',
                    count: session.knownCount,
                    color: Colors.green,
                    icon: Icons.check_circle_outline,
                  ),
                  _StatItem(
                    label: 'Partial',
                    count: session.partialCount,
                    color: Colors.orange,
                    icon: Icons.remove_circle_outline,
                  ),
                  _StatItem(
                    label: 'Again',
                    count: session.againCount,
                    color: Colors.red,
                    icon: Icons.replay,
                  ),
                ],
              ),

              const Spacer(),

              if (hasRetry) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.replay),
                  label: Text(
                    'Retry ${session.retryItems.length} missed question${session.retryItems.length == 1 ? '' : 's'}',
                  ),
                  onPressed: () => _retrySession(context, ref, session),
                ),
                const SizedBox(height: 12),
              ],

              if (topicId.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.article_outlined),
                  label: const Text('Back to Topic'),
                  onPressed: () {
                    ref.read(practiceSessionProvider.notifier).clear();
                    context.goNamed(
                      'topicDetail',
                      pathParameters: {'id': topicId},
                    );
                  },
                ),
              const SizedBox(height: 12),

              FilledButton.icon(
                icon: const Icon(Icons.home_outlined),
                label: const Text('Home'),
                onPressed: () => _goHome(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goHome(BuildContext context, WidgetRef ref) {
    ref.read(practiceSessionProvider.notifier).clear();
    context.goNamed('home');
  }

  Future<void> _retrySession(
      BuildContext context, WidgetRef ref, PracticeSession session) async {
    await ref.read(practiceSessionProvider.notifier).startSession(
          topicId: topicId,
          scope: PracticeScope.topicOnly,
          direction: PracticeDirection.random,
          overrideQueue: session.retryItems,
        );
    if (context.mounted) {
      context.goNamed('practice');
    }
  }
}

// ---------------------------------------------------------------------------
// Stat widgets
// ---------------------------------------------------------------------------

class _StatRow extends StatelessWidget {
  const _StatRow({required this.items});
  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: items
          .map((item) => Expanded(child: _StatCard(item: item)))
          .toList()
          .expand((w) => [w, const SizedBox(width: 8)])
          .toList()
        ..removeLast(),
    );
  }
}

class _StatItem {
  const _StatItem(
      {required this.label,
      required this.count,
      required this.color,
      required this.icon});
  final String label;
  final int count;
  final Color color;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.item});
  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(item.icon, color: item.color, size: 28),
            const SizedBox(height: 8),
            Text(
              '${item.count}',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: item.color, fontWeight: FontWeight.bold),
            ),
            Text(
              item.label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
