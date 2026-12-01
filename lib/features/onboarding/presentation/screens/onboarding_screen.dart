import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../onboarding_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.body,
    this.imageLabel,
  });

  final String image;
  final String title;
  final String body;
  final String? imageLabel;
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _pages = [
    _OnboardingPage(
      image: 'assets/onboarding/tree.png',
      title: 'Your knowledge, in one tree',
      body:
          'Group topics and subtopics so everything you are learning stays connected and easy to find.',
    ),
    _OnboardingPage(
      image: 'assets/onboarding/cards.png',
      title: 'Cards with two sides',
      body:
          'Each card has a prompt on the front and an answer on the back. Add up to 20 cards at once.',
    ),
    _OnboardingPage(
      image: 'assets/onboarding/import.png',
      title: 'Import a text file',
      body:
          'Open a topic and tap Import. One line is one card: question :: answer.',
      imageLabel:
          'Save the file as UTF-8 with a .txt name. Example: apple :: яблоко. '
          'One line is one question. Put :: between the question and the answer. '
          'Only the first :: splits the line. The left side is the question, and the right side is the answer. '
          'Spaces at the start and end of each side are removed. Blank lines are ignored. '
          'A line with no ::, or with an empty question or answer, is skipped.',
    ),
    _OnboardingPage(
      image: 'assets/onboarding/practice.png',
      title: 'Practice until it sticks',
      body:
          'Recall the other side in either direction, rate what you know, and come back to the cards you missed.',
    ),
  ];

  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final replaying = ref.read(onboardingControllerProvider).completed;
    await ref.read(onboardingControllerProvider).complete();
    if (!mounted) return;
    if (replaying && context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _next() {
    _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index > 0) {
          _controller.previousPage(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
          return;
        }
        final replaying = ref.read(onboardingControllerProvider).completed;
        if (replaying && context.canPop()) context.pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: _isLast
                      ? const SizedBox(height: 48)
                      : TextButton(
                          onPressed: _finish,
                          child: const Text('Skip'),
                        ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) => _PageBody(page: _pages[index]),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _index ? colors.primary : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                if (_isLast)
                  FilledButton(
                    onPressed: _finish,
                    child: const Text('Get started'),
                  )
                else
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(140, 48),
                      ),
                      onPressed: _next,
                      child: const Text('Next'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Center(
              child: AspectRatio(
                aspectRatio: 390 / 844,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: colors.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: colors.shadow.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: Image.asset(
                      page.image,
                      fit: BoxFit.cover,
                      semanticLabel: page.imageLabel,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          page.title,
          style: textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          page.body,
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
