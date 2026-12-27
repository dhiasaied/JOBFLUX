import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme.dart';
import 'data/workspace_store.dart';
import 'router.dart';
import 'state/search_state.dart';
import 'state/theme_controller.dart';
import 'state/workspace.dart';

class JobfluxApp extends StatefulWidget {
  const JobfluxApp({super.key, required this.prefs, this.clock, this.start = '/'});
  final SharedPreferences prefs;
  final DateTime Function()? clock;
  final String start;
  @override
  State<JobfluxApp> createState() => _JobfluxAppState();
}

class _JobfluxAppState extends State<JobfluxApp> {
  late final _workspace = Workspace(PrefsStore(widget.prefs), clock: widget.clock);
  late final _theme = ThemeController(widget.prefs);
  late final _search = SearchState();
  late final GoRouter _router = buildRouter(_workspace, widget.start);

  @override
  void dispose() {
    _router.dispose();
    _workspace.dispose();
    _theme.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: _workspace),
          ChangeNotifierProvider.value(value: _theme),
          ChangeNotifierProvider.value(value: _search),
        ],
        child: Consumer<ThemeController>(
          builder: (_, theme, __) => MaterialApp.router(
            title: 'JOBFLUX',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(theme.palette, Brightness.light),
            darkTheme: buildTheme(theme.palette, Brightness.dark),
            themeMode: theme.mode,
            themeAnimationDuration: const Duration(milliseconds: 180),
            routerConfig: _router,
          ),
        ),
      );
}
