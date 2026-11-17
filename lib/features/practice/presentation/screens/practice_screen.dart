import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/confirm_dialog.dart';
import '../../domain/practice_result.dart';
import '../providers/practice_providers.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(practiceSessionProvider);

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Practice')),
        body: const Center(child: Text('No active session.')),
      );
    }

    if (session.isFinished) {
      // Navigate to summary
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.goNamed('summary');
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final item = session.current;
    final question = item.question;
    final isRevealed = session.isRevealed;
    final isBidirectional = item.direction != null;
    final showingBack = item.direction == 'REVERSE';

    // What to show on the visible side
    final visibleSide =
        showingBack ? question.expectedAnswer : question.prompt;
    final hiddenSide =
        showingBack ? question.prompt : question.expectedAnswer;
    final visibleLabel =
        isBidirectional ? (showingBack ? 'Answer side' : 'Prompt side') : 'Question';
    final hiddenLabel =
        isBidirectional ? (showingBack ? 'Prompt side' : 'Answer side') : 'Reference Answer';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final confirmed = await showConfirmDialog(
          context,
          title: 'Exit Session?',
          content: 'Your progress in this session will be saved, but the session will end.',
          confirmLabel: 'Exit',
        );
        if (confirmed && context.mounted) {
          ref.read(practiceSessionProvider.notifier).clear();
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${session.currentIndex + 1} / ${session.totalCount}'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Exit session',
            onPressed: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Exit Session?',
                content: 'Your progress will be saved but the session will end.',
                confirmLabel: 'Exit',
              );
              if (confirmed && context.mounted) {
                ref.read(practiceSessionProvider.notifier).clear();
                context.pop();
              }
            },
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: session.currentIndex / session.totalCount,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Type & direction chip
              Row(
                children: [
                  _InfoChip(
                    label: isBidirectional ? 'Bidirectional' : 'Open-Ended',
                    icon: isBidirectional ? Icons.swap_horiz : Icons.help_outline,
                  ),
                  if (isBidirectional) ...[
                    const SizedBox(width: 8),
                    _InfoChip(
                      label: showingBack ? 'Answer → Prompt' : 'Prompt → Answer',
                      icon: showingBack ? Icons.arrow_back : Icons.arrow_forward,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // Visible side card
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visibleLabel,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: SingleChildScrollView(
                            child: SelectableText(
                              visibleSide,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Hidden / revealed side
              if (!isRevealed)
                FilledButton.icon(
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Reveal Answer'),
                  onPressed: () =>
                      ref.read(practiceSessionProvider.notifier).reveal(),
                )
              else ...[
                // Answer card
                Expanded(
                  child: Card(
                    color: Theme.of(context)
                        .colorScheme
                        .secondaryContainer
                        .withValues(alpha: 0.5),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hiddenLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondary,
                                ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              child: SelectableText(
                                hiddenSide,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Rating buttons
                Text(
                  'How well did you recall?',
                  style: Theme.of(context).textTheme.titleSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _RatingButton(
                        label: 'Again',
                        subtitle: 'Couldn\'t recall',
                        color: Colors.red,
                        icon: Icons.replay,
                        onPressed: () => _rate(ref, PracticeRating.again),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _RatingButton(
                        label: 'Partial',
                        subtitle: 'Missed details',
                        color: Colors.orange,
                        icon: Icons.remove_circle_outline,
                        onPressed: () => _rate(ref, PracticeRating.partial),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _RatingButton(
                        label: 'Known',
                        subtitle: 'Got it!',
                        color: Colors.green,
                        icon: Icons.check_circle_outline,
                        onPressed: () => _rate(ref, PracticeRating.known),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rate(WidgetRef ref, PracticeRating rating) async {
    await ref.read(practiceSessionProvider.notifier).rate(rating);
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String subtitle;
  final Color color;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
