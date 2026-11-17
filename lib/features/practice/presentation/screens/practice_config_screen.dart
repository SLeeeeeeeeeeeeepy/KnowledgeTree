import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/practice_session.dart';
import '../../../questions/domain/question.dart';
import '../providers/practice_providers.dart';

class PracticeConfigScreen extends ConsumerStatefulWidget {
  const PracticeConfigScreen({super.key, required this.topicId});
  final String topicId;

  @override
  ConsumerState<PracticeConfigScreen> createState() =>
      _PracticeConfigScreenState();
}

class _PracticeConfigScreenState extends ConsumerState<PracticeConfigScreen> {
  PracticeScope _scope = PracticeScope.topicAndDescendants;
  PracticeDirection _direction = PracticeDirection.random;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // If the route was navigated with ?descendants=true pre-select tree scope
    // (handled by the calling code setting the default).
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Start Practice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Scope section
          Text('Question Scope', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _RadioCard<PracticeScope>(
            value: PracticeScope.topicOnly,
            groupValue: _scope,
            onChanged: (v) => setState(() => _scope = v),
            title: 'This topic only',
            subtitle: 'Practice questions directly assigned to this topic.',
            icon: Icons.article_outlined,
          ),
          const SizedBox(height: 8),
          _RadioCard<PracticeScope>(
            value: PracticeScope.topicAndDescendants,
            groupValue: _scope,
            onChanged: (v) => setState(() => _scope = v),
            title: 'This topic and all subtopics',
            subtitle: 'Include questions from the entire subtree.',
            icon: Icons.account_tree_outlined,
          ),
          const SizedBox(height: 24),

          // Direction section
          Text('Card Direction', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Applies to bidirectional cards only. Open-ended questions always show prompt → answer.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 8),
          _RadioCard<PracticeDirection>(
            value: PracticeDirection.random,
            groupValue: _direction,
            onChanged: (v) => setState(() => _direction = v),
            title: 'Random',
            subtitle: 'Each card shows a randomly chosen side.',
            icon: Icons.shuffle,
          ),
          const SizedBox(height: 8),
          _RadioCard<PracticeDirection>(
            value: PracticeDirection.forward,
            groupValue: _direction,
            onChanged: (v) => setState(() => _direction = v),
            title: 'Prompt → Answer',
            subtitle: 'Always show the front side first.',
            icon: Icons.arrow_forward,
          ),
          const SizedBox(height: 8),
          _RadioCard<PracticeDirection>(
            value: PracticeDirection.reverse,
            groupValue: _direction,
            onChanged: (v) => setState(() => _direction = v),
            title: 'Answer → Prompt',
            subtitle: 'Always show the back side first.',
            icon: Icons.arrow_back,
          ),
          const SizedBox(height: 32),

          _loading
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Session'),
                  onPressed: _startSession,
                ),
        ],
      ),
    );
  }

  Future<void> _startSession() async {
    setState(() => _loading = true);
    try {
      await ref.read(practiceSessionProvider.notifier).startSession(
            topicId: widget.topicId,
            scope: _scope,
            direction: _direction,
          );

      final session = ref.read(practiceSessionProvider);
      if (session != null && session.queue.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'No questions found for this scope. Add some questions first.')),
          );
        }
        return;
      }

      if (mounted) {
        context.pushNamed('practice');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// ---------------------------------------------------------------------------
// Radio card widget
// ---------------------------------------------------------------------------

class _RadioCard<T> extends StatelessWidget {
  const _RadioCard({
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final T value;
  final T groupValue;
  final ValueChanged<T> onChanged;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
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
            ),
            const SizedBox(width: 8),
            Icon(icon, color: isSelected ? colors.primary : colors.outline),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
