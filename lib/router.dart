import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/onboarding/presentation/onboarding_controller.dart';
import 'features/onboarding/presentation/screens/onboarding_screen.dart';
import 'features/practice/presentation/screens/practice_config_screen.dart';
import 'features/practice/presentation/screens/practice_screen.dart';
import 'features/practice/presentation/screens/session_summary_screen.dart';
import 'features/questions/presentation/screens/question_form_screen.dart';
import 'features/settings/presentation/screens/settings_screen.dart';
import 'features/topics/presentation/screens/home_screen.dart';
import 'features/topics/presentation/screens/topic_detail_screen.dart';
import 'features/topics/presentation/screens/topic_form_screen.dart';
import 'features/topics/presentation/screens/topic_tree_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboarding = ref.watch(onboardingControllerProvider);
  final router = createRouter(onboarding);
  ref.onDispose(router.dispose);
  return router;
});

GoRouter createRouter(OnboardingController onboarding) {
  return GoRouter(
    initialLocation: onboarding.completed ? '/' : '/onboarding',
    refreshListenable: onboarding,
    redirect: (context, state) {
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarding.completed && !onOnboarding) return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (ctx, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (ctx, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/tree',
        name: 'tree',
        builder: (ctx, state) => const TopicTreeScreen(),
      ),
      GoRoute(
        path: '/topic/new',
        name: 'topicNew',
        builder: (ctx, state) {
          final parentId = state.uri.queryParameters['parentId'];
          return TopicFormScreen(parentId: parentId);
        },
      ),
      GoRoute(
        path: '/topic/:id',
        name: 'topicDetail',
        builder: (ctx, state) => TopicDetailScreen(topicId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            name: 'topicEdit',
            builder: (ctx, state) => TopicFormScreen(editId: state.pathParameters['id']),
          ),
          GoRoute(
            path: 'practice',
            name: 'practiceConfig',
            builder: (ctx, state) =>
                PracticeConfigScreen(topicId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/question/new',
        name: 'questionNew',
        builder: (ctx, state) {
          final topicId = state.uri.queryParameters['topicId']!;
          return QuestionFormScreen(topicId: topicId);
        },
      ),
      GoRoute(
        path: '/question/:id/edit',
        name: 'questionEdit',
        builder: (ctx, state) => QuestionFormScreen(editId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/practice',
        name: 'practice',
        builder: (ctx, state) => const PracticeScreen(),
      ),
      GoRoute(
        path: '/practice/summary',
        name: 'summary',
        builder: (ctx, state) {
          final topicId = state.uri.queryParameters['topicId'] ?? '';
          return SessionSummaryScreen(topicId: topicId);
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (ctx, state) => const SettingsScreen(),
      ),
    ],
  );
}
