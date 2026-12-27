import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'features/analytics_screen.dart';
import 'features/application_screen.dart';
import 'features/assistant_screen.dart';
import 'features/automations_screen.dart';
import 'features/call_screen.dart';
import 'features/colours_screen.dart';
import 'features/company_screen.dart';
import 'features/emails_screen.dart';
import 'features/goal_screen.dart';
import 'features/home_screen.dart';
import 'features/interviews_screen.dart';
import 'features/job_screen.dart';
import 'features/lists_screen.dart';
import 'features/person_screen.dart';
import 'features/pipeline_screen.dart';
import 'features/queue_screen.dart';
import 'features/search_screen.dart';
import 'features/sequence_editor.dart';
import 'features/sequence_screen.dart';
import 'features/sequences_screen.dart';
import 'features/settings_screen.dart';
import 'features/shell.dart';
import 'features/tasks_screen.dart';
import 'features/welcome_screen.dart';
import 'features/write_screen.dart';
import 'state/workspace.dart';

GoRouter buildRouter(Workspace ws, String start) {
  String id(GoRouterState s) => s.pathParameters['id']!;
  GoRoute tab(String path, Widget page) => GoRoute(
      path: path,
      pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey,
            child: page,
            transitionDuration: const Duration(milliseconds: 160),
            transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
          ));
  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(path: path, builder: (_, s) => build(s));
  return GoRouter(
    initialLocation: start,
    refreshListenable: ws,
    redirect: (_, s) {
      final at = s.matchedLocation == '/welcome';
      if (!ws.welcomed) return at ? null : '/welcome';
      return at ? '/' : null;
    },
    errorBuilder: (_, __) => const LostScreen(),
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      ShellRoute(
        builder: (_, s, child) => Shell(at: s.uri.path, child: child),
        routes: [
          tab('/', const HomeScreen()),
          tab('/search', const SearchScreen()),
          tab('/sequences', const SequencesScreen()),
          tab('/tasks', const TasksScreen()),
          tab('/pipeline', const PipelineScreen()),
          page('/person/:id', (s) => PersonScreen(id(s))),
          page('/company/:id', (s) => CompanyScreen(id(s))),
          page('/job/:id', (s) => JobScreen(id(s))),
          page('/application/:id', (s) => ApplicationScreen(id(s))),
          page('/sequence/new', (s) => const SequenceEditor()),
          page('/sequence/:id', (s) => SequenceScreen(id(s))),
          page('/sequence/:id/edit', (s) => SequenceEditor(id: id(s))),
          page('/write', (s) => WriteScreen(
              personId: s.uri.queryParameters['person'], taskId: s.uri.queryParameters['task'], mailId: s.uri.queryParameters['mail'], jobId: s.uri.queryParameters['job'])),
          page('/call', (s) => CallScreen(personId: s.uri.queryParameters['person'] ?? '', taskId: s.uri.queryParameters['task'])),
          page('/queue', (s) => const QueueScreen()),
          page('/lists', (s) => const ListsScreen()),
          page('/list/:id', (s) => ListScreen(id(s))),
          page('/emails', (s) => const EmailsScreen()),
          page('/interviews', (s) => const InterviewsScreen()),
          page('/interview/:id', (s) => InterviewScreen(id(s))),
          page('/automations', (s) => const AutomationsScreen()),
          page('/analytics', (s) => const AnalyticsScreen()),
          page('/goal', (s) => const GoalScreen()),
          page('/colours', (s) => const ColoursScreen()),
          page('/settings', (s) => const SettingsScreen()),
          page('/ask', (s) => AssistantScreen(first: s.uri.queryParameters['q'])),
        ],
      ),
    ],
  );
}
