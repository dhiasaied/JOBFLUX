import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

typedef Place = ({String path, String label, IconData icon});

const tabs = <Place>[
  (path: '/', label: 'Home', icon: Icons.home_outlined),
  (path: '/search', label: 'Search', icon: Icons.search_rounded),
  (path: '/sequences', label: 'Sequences', icon: Icons.send_outlined),
  (path: '/tasks', label: 'Tasks', icon: Icons.check_circle_outline_rounded),
  (path: '/pipeline', label: 'Pipeline', icon: Icons.view_week_outlined),
];
const more = <Place>[
  (path: '/ask', label: 'Assistant', icon: Icons.auto_awesome_outlined),
  (path: '/lists', label: 'Lists', icon: Icons.format_list_bulleted_rounded),
  (path: '/emails', label: 'Emails', icon: Icons.mail_outline_rounded),
  (path: '/interviews', label: 'Interviews', icon: Icons.event_outlined),
  (path: '/automations', label: 'Automations', icon: Icons.bolt_outlined),
  (path: '/analytics', label: 'Analytics', icon: Icons.bar_chart_rounded),
  (path: '/goal', label: 'Match score', icon: Icons.tune_rounded),
  (path: '/colours', label: 'Colours', icon: Icons.palette_outlined),
  (path: '/settings', label: 'Settings', icon: Icons.settings_outlined),
];

/// Bottom tabs on a phone, a full side menu on wide windows.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.at, required this.child});
  final String at;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.wide) {
      return Material(
        color: context.jf.bg,
        child: Row(children: [
          _Side(at: at),
          Expanded(child: MediaQuery.removePadding(context: context, removeLeft: true, child: child)),
        ]),
      );
    }
    if (!tabs.any((t) => t.path == at)) return child;
    return Column(children: [
      Expanded(child: MediaQuery.removePadding(context: context, removeBottom: true, child: child)),
      _Bottom(at: at),
    ]);
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.at});
  final String at;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final due = context.select<Workspace, int>((w) => w.todayTasks.length);
    return Material(
      color: c.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (final t in tabs)
              Expanded(
                child: Semantics(
                  button: true, selected: t.path == at,
                  label: t.path == '/tasks' && due > 0 ? '${t.label}, $due due' : t.label,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => context.go(t.path),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 7, bottom: 8),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedContainer(
                          duration: Duration(milliseconds: context.calm ? 0 : 200),
                          curve: Curves.easeOutCubic,
                          width: t.path == at ? 54 : 34, height: 30,
                          decoration: BoxDecoration(color: t.path == at ? c.flare : c.flare.withValues(alpha: 0), borderRadius: BorderRadius.circular(9)),
                          child: Badge(
                            isLabelVisible: t.path == '/tasks' && due > 0, label: Text('$due'), backgroundColor: c.panel, textColor: c.onPanel, offset: const Offset(-4, 1),
                            child: Center(child: Icon(t.icon, size: 22, color: t.path == at ? c.onFlare : c.soft)),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(t.label, maxLines: 1, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                            style: context.type.labelSmall!.copyWith(fontSize: 11.5, height: 1.2, fontWeight: t.path == at ? FontWeight.w700 : FontWeight.w500, color: t.path == at ? c.text : c.soft)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.at});
  final String at;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final due = context.select<Workspace, int>((w) => w.todayTasks.length);
    Widget item(Place p) {
      final on = p.path == '/' ? at == '/' : at.startsWith(p.path) || (p.path == '/sequences' && at.startsWith('/sequence')) || (p.path == '/lists' && at.startsWith('/list')) || (p.path == '/interviews' && at.startsWith('/interview'));
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
        child: Material(
          color: on ? c.flare : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.go(p.path),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                Icon(p.icon, size: 20, color: on ? c.onFlare : c.panelSoft),
                const SizedBox(width: 12),
                Expanded(child: Text(p.label, style: context.type.labelLarge!.copyWith(height: 1.2, color: on ? c.onFlare : c.onPanel))),
                if (p.path == '/tasks' && due > 0) Text('$due', style: context.type.labelMedium!.copyWith(color: on ? c.onFlare : c.onPanel)),
              ]),
            ),
          ),
        ),
      );
    }

    return Material(
      color: c.panel,
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: 228,
          child: ListView(padding: const EdgeInsets.symmetric(vertical: 20), children: [
            Padding(padding: const EdgeInsets.fromLTRB(24, 4, 24, 22), child: Align(alignment: Alignment.centerLeft, child: Wordmark(color: c.onPanel))),
            for (final t in tabs) item(t),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), child: Divider(color: c.panelLine)),
            for (final m in more) item(m),
          ]),
        ),
      ),
    );
  }
}

/// The button in the top corner of the main pages: every other section.
class MoreButton extends StatelessWidget {
  const MoreButton({super.key});
  @override
  Widget build(BuildContext context) {
    if (context.wide) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'All sections',
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => openSheet<void>(context, 'All sections', (sheet) {
        return LayoutBuilder(builder: (_, box) {
          final w = (box.maxWidth - 20) / 3;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in more)
              SizedBox(
                width: w,
                child: Panel(
                  color: context.jf.sunken, border: context.jf.sunken, padding: const EdgeInsets.fromLTRB(12, 14, 6, 12),
                  onTap: () {
                    Navigator.pop(sheet);
                    context.push(p.path);
                  },
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(p.icon),
                    const SizedBox(height: 14),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(p.label, style: context.type.labelMedium)),
                  ]),
                ),
              ),
          ]);
        });
      }),
    );
  }
}

/// Title bar of the five main pages.
AppBar tabBar(BuildContext context, String title, {List<Widget> actions = const []}) => AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: context.wide ? 28 : 18,
      title: Semantics(header: true, child: Text(title, style: context.type.headlineMedium)),
      toolbarHeight: 64,
      actions: [...actions, const MoreButton(), SizedBox(width: context.wide ? 20 : 6)],
    );

/// Title bar of every other page. A page opened straight from a link has
/// nothing to go back to, so it offers Home instead.
AppBar pageBar(BuildContext context, {Widget? title, List<Widget>? actions, Color? backgroundColor, Color? foregroundColor, IconThemeData? iconTheme}) => AppBar(
      title: title, actions: actions, backgroundColor: backgroundColor, foregroundColor: foregroundColor, iconTheme: iconTheme,
      leading: context.canPop() || context.wide
          ? null
          : IconButton(tooltip: 'Home', style: IconButton.styleFrom(foregroundColor: foregroundColor), onPressed: () => context.go('/'), icon: const Icon(Icons.home_outlined)),
    );

/// Shown for a link to something that is no longer there.
class LostScreen extends StatelessWidget {
  const LostScreen({super.key, this.what = 'This page'});
  final String what;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context),
        body: PageBody(children: [
          Empty('$what is not here', 'It may have been removed. Your other work is untouched.', action: 'Go to Home', onAction: () => context.go('/'), icon: Icons.explore_off_outlined),
        ]),
      );
}
