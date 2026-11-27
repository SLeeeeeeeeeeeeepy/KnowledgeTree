import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/database/sample_data.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../practice/presentation/providers/practice_providers.dart';
import '../../../questions/presentation/providers/question_providers.dart';
import '../../../topics/presentation/providers/topic_providers.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>((ref) async {
  return PackageInfo.fromPlatform();
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packageInfoAsync = ref.watch(_packageInfoProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme Mode',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (newSelection) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(newSelection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          const _SectionHeader('Introduction'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: OutlinedButton.icon(
              onPressed: () => context.pushNamed('onboarding'),
              icon: const Icon(Icons.slideshow_outlined),
              label: const Text('Show onboarding'),
            ),
          ),
          const Divider(),
          const _SectionHeader('About'),
          packageInfoAsync.when(
            loading: () => const ListTile(title: Text('Loading...')),
            error: (_, _) => const ListTile(title: Text('Unknown version')),
            data: (info) => ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('App Version'),
              trailing: Text(
                '${info.version} (${info.buildNumber})',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          const Divider(),
          const _SectionHeader('Data'),
          ListTile(
            leading: Icon(
              Icons.auto_stories_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Загрузить тестовые данные'),
            subtitle: const Text('Добавить «Английские слова» (50 карточек) и дерево «История США»'),
            onTap: () => _loadSampleData(context, ref),
          ),
          ListTile(
            leading: Icon(
              Icons.delete_forever_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            title: const Text('Clear Practice History'),
            subtitle: const Text('Delete all practice results. Topics and questions are kept.'),
            onTap: () => _clearHistory(context, ref),
          ),
          ListTile(
            leading: Icon(
              Icons.warning_amber_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            title: const Text('Clear All Data'),
            subtitle: const Text('Delete all topics, questions, and practice history. This cannot be undone.'),
            onTap: () => _clearAll(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSampleData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Загрузить тестовые данные?',
      content:
          'Будут добавлены топики «Английские слова» (50 двусторонних карточек) и «История США» со структурой подтем и карточек.',
      confirmLabel: 'Загрузить',
    );
    if (confirmed && context.mounted) {
      final topicRepo = ref.read(topicRepositoryProvider);
      final questionRepo = ref.read(questionRepositoryProvider);
      await SampleDataLoader.loadSampleData(topicRepo, questionRepo, skipIfExists: false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Тестовые данные успешно загружены!')),
        );
      }
    }
  }

  Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear Practice History',
      content: 'All practice results will be permanently deleted. Your topics and questions will be kept.',
      confirmLabel: 'Clear',
    );
    if (confirmed && context.mounted) {
      await ref.read(practiceResultRepositoryProvider).deleteAllResults();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Practice history cleared.')),
        );
      }
    }
  }

  Future<void> _clearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear All Data',
      content:
          'This will permanently delete ALL topics, subtopics, questions, and practice results. There is no way to undo this.',
      confirmLabel: 'Delete Everything',
    );
    if (!confirmed || !context.mounted) return;

    // Double-confirm for destructive action
    final doubleConfirmed = await showConfirmDialog(
      context,
      title: 'Are you sure?',
      content: 'This action is irreversible.',
      confirmLabel: 'Yes, Delete All',
    );
    if (!doubleConfirmed) return;

    // Delete all root topics (cascade deletes children and questions)
    final topics = await ref.read(topicRepositoryProvider).getAllTopics();
    final roots = topics.where((t) => t.parentId == null).toList();
    for (final root in roots) {
      await ref.read(topicRepositoryProvider).deleteTopic(root.id);
    }
    await ref.read(practiceResultRepositoryProvider).deleteAllResults();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All data deleted.')),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
