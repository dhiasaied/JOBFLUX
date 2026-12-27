import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/analytics.dart';
import '../domain/models.dart';
import '../domain/search.dart';
import '../state/search_state.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/flux_band.dart';
import '../widgets/logo.dart';
import 'shell.dart';
import 'tiles.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf, now = ws.now();
    final due = ws.todayTasks, next = ws.upcoming.firstOrNull;
    final counts = [for (final s in Stage.values) ws.inStage(s).length];
    final matches = ws.findJobs(const Query()).where((j) => ws.applicationFor(j.id) == null).take(4).toList();
    final hello = now.hour < 12 ? 'Good morning' : now.hour < 18 ? 'Good afternoon' : 'Good evening';
    final line = [
      due.isEmpty ? 'Nothing is due today.' : '${count(due.length, 'task')} to do today.',
      if (next != null && daysBetween(now, next.at) <= 7) '${next.title}, ${relativeDay(next.at, now).toLowerCase()} at ${clock(next.at)}.',
    ].join(' ');

    final today = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Today', action: 'All tasks', onAction: () => context.go('/tasks')),
      if (due.isEmpty)
        Panel(child: Text('You are clear for today. New steps from your sequences will land here.', style: context.type.bodyMedium))
      else ...[
        RowGroup(children: [for (final t in due.take(3)) TaskTile(t)]),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: () => context.push('/queue'), icon: const Icon(Icons.play_arrow_rounded), label: Text('Work through ${due.length == 1 ? 'it' : 'all ${due.length}'}')),
      ],
      if (next != null) ...[const SizedBox(height: 18), _NextInterview(next)],
    ]);
    final found = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Jobs that fit you', action: 'See all', onAction: () {
        context.read<SearchState>().show(SearchKind.jobs, const Query());
        context.go('/search');
      }),
      if (matches.isEmpty) Text('Every job in the directory is already in your pipeline.', style: context.type.bodySmall) else RowGroup(children: [for (final j in matches) JobTile(j)]),
    ]);

    return Scaffold(
      appBar: context.wide
          ? null
          : AppBar(automaticallyImplyLeading: false, titleSpacing: 18, title: const Wordmark(), actions: const [MoreButton(), SizedBox(width: 6)]),
      body: SafeArea(
        top: context.wide,
        child: PageBody(width: 1040, top: context.wide ? 32 : 10, children: [
          Text(ws.me.isEmpty ? hello : '$hello, ${ws.me.split(' ').first}', style: context.type.displaySmall!.copyWith(fontSize: context.wide ? 38 : 31)),
          const SizedBox(height: 8),
          Text(line, style: context.type.bodyLarge!.copyWith(color: c.soft)),
          const SizedBox(height: 18),
          _AskBar(),
          const SizedBox(height: 14),
          _Stream(counts),
          if (context.wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: today), const SizedBox(width: 28), Expanded(child: found)])
          else ...[today, found],
          _Week(ws),
        ]),
      ),
    );
  }
}

class _AskBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Panel(
        onTap: () => context.push('/ask'),
        padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
        child: Row(children: [
          Expanded(child: Text('Ask for people, companies or jobs', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodyLarge!.copyWith(color: context.jf.soft))),
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: context.jf.flare, borderRadius: BorderRadius.circular(9)),
            child: Icon(Icons.arrow_forward_rounded, color: context.jf.onFlare),
          ),
        ]),
      );
}

class _Stream extends StatelessWidget {
  const _Stream(this.counts);
  final List<int> counts;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, n = counts.fold(0, (a, b) => a + b);
    return Panel(
      color: c.panel, border: c.panel, padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(n == 0 ? 'Your pipeline starts here' : '${count(n, 'application')} in motion', style: context.type.titleLarge!.copyWith(color: c.onPanel)),
        const SizedBox(height: 3),
        Text(n == 0 ? 'Add a job and it becomes a line in this stream.' : 'Each line is one application, turning off at its stage.', style: context.type.bodySmall!.copyWith(color: c.panelSoft)),
        const SizedBox(height: 16),
        FluxBand(counts: counts, onStage: (s) => context.go('/pipeline?stage=${s.name}')),
      ]),
    );
  }
}

class _NextInterview extends StatelessWidget {
  const _NextInterview(this.i);
  final Interview i;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, now = context.read<Workspace>().now(), done = i.prep.where((p) => p.done).length;
    return Panel(
      onTap: () => context.push('/interview/${i.id}'),
      child: Row(children: [
        Container(
          width: 52, padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: c.tint, borderRadius: BorderRadius.circular(9)),
          child: Column(children: [
            Text(weekday(i.at), style: context.type.labelSmall!.copyWith(color: c.text, height: 1.1)),
            Text('${i.at.day}', style: TextStyle(fontFamily: display, fontSize: 22, height: 1.15, fontWeight: FontWeight.w600, color: c.text)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(i.title, style: context.type.titleMedium!.copyWith(height: 1.25)),
            const SizedBox(height: 3),
            Text('${relativeDay(i.at, now)} at ${clock(i.at)} · ${i.kind.label} · $done of ${i.prep.length} prepared', style: context.type.bodySmall),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: c.soft),
      ]),
    );
  }
}

class _Week extends StatelessWidget {
  const _Week(this.ws);
  final Workspace ws;
  @override
  Widget build(BuildContext context) {
    final r = Report(days: 7, now: ws.now(), history: ws.history, mails: ws.mails, applications: ws.applications, sequences: ws.sequences);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Last 7 days', action: 'Analytics', onAction: () => context.push('/analytics')),
      Panel(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Row(children: [
          for (final (n, l) in [(r.applied, 'Applied'), (r.emails, 'Emails'), (r.replies, 'Replies'), (r.calls, 'Calls')])
            Expanded(
              child: MergeSemantics(
                child: Column(children: [
                  Text('$n', style: context.type.headlineSmall),
                  const SizedBox(height: 2),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(l, style: context.type.bodySmall)),
                ]),
              ),
            ),
        ]),
      ),
    ]);
  }
}
