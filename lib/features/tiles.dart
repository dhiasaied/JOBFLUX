// List rows for people, companies, jobs and tasks, shared by several pages.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';

class PersonTile extends StatelessWidget {
  const PersonTile(this.person, {super.key, this.picked, this.onPick, this.end});
  final Person person;
  final bool? picked;
  final VoidCallback? onPick;
  final Widget? end;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), p = person;
    return _Pickable(
      picked: picked, onPick: onPick, name: p.name,
      lead: Avatar(p),
      child: Line(
        onTap: () => context.push('/person/${p.id}'),
        title: p.name,
        sub: [p.title, ws.companyName(p)].where((s) => s.isNotEmpty).join(' · '),
        end: end ??
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (ws.saved.contains(p.id)) Icon(Icons.bookmark_rounded, size: 18, color: context.jf.flareText, semanticLabel: 'Saved'),
              const SizedBox(width: 8),
              ScoreBadge(ws.personScore(p)),
            ]),
      ),
    );
  }
}

class CompanyTile extends StatelessWidget {
  const CompanyTile(this.company, {super.key, this.picked, this.onPick});
  final Company company;
  final bool? picked;
  final VoidCallback? onPick;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = company, open = ws.jobsAt(c.id).length;
    return _Pickable(
      picked: picked, onPick: onPick, name: c.name,
      lead: CompanyMark(c.name),
      child: Line(
        onTap: () => context.push('/company/${c.id}'),
        title: c.name,
        sub: '${c.industry} · ${c.city} · ${count(open, 'open job')}',
        end: ScoreBadge(ws.companyScore(c)),
      ),
    );
  }
}

class JobTile extends StatelessWidget {
  const JobTile(this.job, {super.key, this.picked, this.onPick});
  final Job job;
  final bool? picked;
  final VoidCallback? onPick;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), j = job, c = ws.company(j.companyId)!, a = ws.applicationFor(j.id);
    return _Pickable(
      picked: picked, onPick: onPick, name: j.title,
      lead: CompanyMark(c.name),
      child: InkWell(
        onTap: () => context.push('/job/${j.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(j.title, style: context.type.titleMedium!.copyWith(height: 1.25)),
                const SizedBox(height: 3),
                Text('${c.name} · ${j.city}', style: context.type.bodySmall),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Tag(j.mode.label),
                  Tag(salary(j.min, j.max)),
                  if (a != null) Tag(a.open ? a.stage.label : 'Closed', icon: Icons.moving_rounded, fill: context.jf.flareTint),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            ScoreBadge(ws.jobScore(j)),
          ]),
        ),
      ),
    );
  }
}

class _Pickable extends StatelessWidget {
  const _Pickable({required this.picked, required this.onPick, required this.lead, required this.child, required this.name});
  final bool? picked;
  final VoidCallback? onPick;
  final Widget lead, child;
  final String name;
  @override
  Widget build(BuildContext context) {
    final on = picked ?? false;
    return ColoredBox(
      color: on ? context.jf.flareTint : Colors.transparent,
      child: Row(children: [
        // The picture doubles as the select button, so rows stay quiet.
        Semantics(
          button: onPick != null, checked: onPick == null ? null : on, label: onPick == null ? null : 'Select $name',
          child: InkResponse(
            onTap: onPick,
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: context.calm ? 0 : 160),
                child: on
                    ? Container(key: const ValueKey(1), width: 42, height: 42, decoration: BoxDecoration(color: context.jf.flare, shape: BoxShape.circle), child: Icon(Icons.check_rounded, color: context.jf.onFlare))
                    : KeyedSubtree(key: const ValueKey(0), child: lead),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ]),
    );
  }
}

class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key});
  final Task task;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf, t = task, p = ws.person(t.personId), now = ws.now();
    final late = !t.done && daysBetween(now, t.due) < 0;
    final when = t.done ? 'Done ${relativeDay(t.doneAt!, now).toLowerCase()}' : relativeDay(t.due, now);
    final row = InkWell(
      onTap: t.done ? (p == null ? null : () => context.push('/person/${p.id}')) : () => startTask(context, t),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 14, 8),
        child: Row(children: [
          IconButton(
            tooltip: t.done ? 'Done' : 'Mark as done',
            onPressed: t.done ? null : () => finishTask(context, t),
            icon: Icon(t.done ? Icons.check_circle_rounded : Icons.circle_outlined, color: t.done ? c.good : c.soft, size: 24),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(taskTitle(ws, t), style: context.type.titleMedium!.copyWith(height: 1.25, color: t.done ? c.soft : null)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(channelIcon(t.channel), size: 15, color: c.soft),
                const SizedBox(width: 5),
                Flexible(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: when, style: late ? TextStyle(color: c.bad, fontWeight: FontWeight.w600) : null),
                      if (t.sequenceId != null) TextSpan(text: ' · ${t.title}') else if (p != null) TextSpan(text: ' · ${p.name}'),
                    ]),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodySmall,
                  ),
                ),
              ]),
            ]),
          ),
          if (t.high && !t.done) ...[const SizedBox(width: 8), Tag('Priority', color: c.warn, fill: c.warnTint)],
        ]),
      ),
    );
    if (t.done) return row;
    return Dismissible(
      key: ValueKey('${t.id}-${t.due}'),
      background: _swipe(c.good, c.on(c.good), Icons.check_rounded, 'Done', Alignment.centerLeft),
      secondaryBackground: _swipe(c.tint, c.text, Icons.schedule_rounded, 'Tomorrow', Alignment.centerRight),
      confirmDismiss: (d) async {
        if (d == DismissDirection.startToEnd) {
          finishTask(context, t);
        } else {
          ws.snooze(t, 1);
          say(context, 'Moved to ${relativeDay(t.due, ws.now()).toLowerCase()}', undo: true);
        }
        // The list rebuilds from the workspace, so nothing is removed by hand.
        return false;
      },
      child: row,
    );
  }

  Widget _swipe(Color bg, Color fg, IconData icon, String label, Alignment side) => Container(
        color: bg, alignment: side, padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: fg), const SizedBox(width: 8), Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600))]),
      );
}
