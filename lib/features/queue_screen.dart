import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';

/// Today's tasks, one at a time.
class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key});
  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  late final _ids = [for (final t in context.read<Workspace>().todayTasks) t.id];
  final _skipped = <String>{};

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf;
    final open = {for (final t in ws.todayTasks) t.id: t};
    final left = [
      for (final id in _ids)
        if (open.containsKey(id) && !_skipped.contains(id)) open[id]!
    ];
    final done = ws.tasks.where((t) => _ids.contains(t.id) && t.done).length, gone = _ids.length - left.length;
    return Scaffold(
      backgroundColor: c.panel,
      appBar: AppBar(
        backgroundColor: c.panel,
        foregroundColor: c.onPanel,
        iconTheme: IconThemeData(color: c.onPanel),
        leading: IconButton(
            tooltip: 'Close', style: IconButton.styleFrom(foregroundColor: c.onPanel), onPressed: () => context.canPop() ? context.pop() : context.go('/tasks'), icon: const Icon(Icons.close_rounded)),
        title: Text(left.isEmpty ? 'Finished' : '${gone + 1} of ${_ids.length}', style: context.type.titleLarge!.copyWith(color: c.onPanel)),
      ),
      bottomNavigationBar: left.isEmpty ? null : _Buttons(left.first, onSkip: () => setState(() => _skipped.add(left.first.id))),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Row(children: [
                  for (var i = 0; i < _ids.length; i++)
                    Expanded(
                        child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(color: i < gone ? c.flare : c.panelLine, borderRadius: BorderRadius.circular(3)))),
                ]),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: context.calm ? 0 : 320),
                  layoutBuilder: (now, old) => Stack(alignment: Alignment.topCenter, children: [...old, if (now != null) now]),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.12, 0), end: Offset.zero).animate(a), child: w)),
                  child: left.isEmpty ? _End(done: done, skipped: _skipped.length) : _One(left.first, key: ValueKey(left.first.id)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _One extends StatelessWidget {
  const _One(this.t, {super.key});
  final Task t;
  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>(), c = context.jf, p = ws.person(t.personId);
    final last = p == null ? <Activity>[] : ws.historyOf(personId: p.id).take(3).toList();
    final step = ws.sequence(t.sequenceId)?.steps.elementAtOrNull(t.step ?? 0);
    final hint = p == null || step == null || t.channel == Channel.action ? '' : ws.fillFor(step.body, p);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Panel(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(channelIcon(t.channel), size: 19, color: c.flareText),
            const SizedBox(width: 8),
            Expanded(child: Text(t.sequenceId == null ? t.channel.label : t.title, style: context.type.labelMedium)),
            if (t.high) Tag('Priority', color: c.warn, fill: c.warnTint),
          ]),
          const SizedBox(height: 14),
          Text(taskTitle(ws, t), style: context.type.headlineMedium),
          if (p != null) ...[
            const SizedBox(height: 16),
            Row(children: [
              Avatar(p),
              const SizedBox(width: 12),
              Expanded(child: Text('${p.title}\n${ws.companyName(p)}', style: context.type.bodyMedium)),
              ScoreBadge(ws.personScore(p)),
            ]),
          ],
          if (hint.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(9)), child: Text(hint, style: context.type.bodyMedium)),
          ],
          if (last.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Before this', style: context.type.labelMedium),
            for (final a in last)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(kindIcon(a.kind), size: 17, color: c.soft),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${a.text} · ${relativeDay(a.at, ws.now()).toLowerCase()}', style: context.type.bodySmall)),
                ]),
              ),
          ],
        ]),
      ),
    );
  }
}

/// Lives in the bottom slot of the page, so messages float above it.
class _Buttons extends StatelessWidget {
  const _Buttons(this.t, {required this.onSkip});
  final Task t;
  final VoidCallback onSkip;
  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>(), c = context.jf, p = ws.person(t.personId);
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: () => p != null && t.channel != Channel.action ? startTask(context, t) : finishTask(context, t),
                child: Text(p == null
                    ? 'Mark as done'
                    : switch (t.channel) { Channel.email => 'Open the draft', Channel.call => 'Start the call', Channel.network => 'See the note', Channel.action => 'Mark as done' }),
              ),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                TextButton(style: TextButton.styleFrom(foregroundColor: c.onPanel), onPressed: onSkip, child: const Text('Skip for now')),
                TextButton(style: TextButton.styleFrom(foregroundColor: c.onPanel), onPressed: () => ws.snooze(t, 1), child: const Text('Tomorrow')),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.done, required this.skipped});
  final int done, skipped;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.task_alt_rounded, size: 44, color: c.flare),
        const SizedBox(height: 18),
        Text(done == 0 ? 'Nothing left in this queue' : '${count(done, 'task')} done', style: context.type.displaySmall!.copyWith(color: c.onPanel)),
        const SizedBox(height: 8),
        Text(skipped == 0 ? 'That is all for today.' : '$skipped skipped, still waiting in Tasks.', style: context.type.bodyLarge!.copyWith(color: c.panelSoft)),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => context.go('/'), child: const Text('Back to Home')),
      ]),
    );
  }
}
