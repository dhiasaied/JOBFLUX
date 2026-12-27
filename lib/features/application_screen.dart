import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'interviews_screen.dart';
import 'pipeline_screen.dart';
import 'shell.dart';
import 'tiles.dart';

class ApplicationScreen extends StatelessWidget {
  const ApplicationScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), a = ws.application(id), c = context.jf;
    if (a == null) return const LostScreen(what: 'This application');
    final job = ws.job(a.jobId), who = ws.person(a.contactId), meets = ws.interviews.where((i) => i.appId == id).toList()..sort((x, y) => y.at.compareTo(x.at));
    return Scaffold(
      appBar: pageBar(context, actions: [
        PopupMenuButton<String>(
          tooltip: 'More',
          onSelected: (v) {
            if (v == 'delete') {
              context.pop();
              ws.removeApplication(a);
              say(context, '${a.role} deleted', undo: true);
            } else {
              _close(context, ws, a);
            }
          },
          itemBuilder: (_) => [if (a.open) const PopupMenuItem(value: 'close', child: Text('Close application')), const PopupMenuItem(value: 'delete', child: Text('Delete'))],
        ),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Row(children: [
          CompanyMark(a.company, size: 60),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(a.role, style: context.type.headlineSmall)),
              const SizedBox(height: 4),
              Text('${a.company} · ${salary(a.min, a.max)}', style: context.type.bodyMedium),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        _Track(a, onMove: (s) => moveTo(context, a, s)),
        if (!a.open) ...[const SizedBox(height: 12), Tag('Closed ${relativeDay(a.closedAt!, ws.now()).toLowerCase()}: ${a.closedWhy}', fill: c.badTint, color: c.bad)],
        const SizedBox(height: 14),
        Panel(
          onTap: () async {
            final t = await askText(context, 'Next step', initial: a.next, hint: 'Send two references');
            if (t != null) ws.setNext(a, t);
          },
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Next step', style: context.type.bodySmall),
                const SizedBox(height: 2),
                Text(a.next.isEmpty ? 'Decide what comes next' : a.next, style: context.type.titleMedium!.copyWith(color: a.next.isEmpty ? c.soft : null)),
              ]),
            ),
            Icon(Icons.edit_outlined, size: 19, color: c.soft),
          ]),
        ),
        SectionTitle('Interviews', action: 'Plan one', onAction: () => planInterview(context, app: a)),
        if (meets.isEmpty) Text('No interview planned.', style: context.type.bodySmall) else RowGroup(children: [for (final i in meets) InterviewTile(i)]),
        if (job != null) ...[const SectionTitle('Job'), RowGroup(children: [JobTile(job)])],
        if (who != null) ...[const SectionTitle('Contact'), RowGroup(children: [PersonTile(who)])],
        SectionTitle('Notes and history', action: 'Add note', onAction: () async {
          final t = await askText(context, 'Note about this application', lines: 3, hint: 'What should you remember?');
          if (t != null) ws.addNote(t, appId: id);
        }),
        Timeline(ws.historyOf(appId: id)),
      ]),
    );
  }

  void _close(BuildContext context, Workspace ws, Application a) => openSheet<void>(
        context, 'Why close it?',
        (sheet) => RowGroup(children: [
          for (final w in const ['Not the right fit', 'They chose someone else', 'No answer', 'I changed my mind', 'I accepted another offer'])
            Line(title: w, onTap: () {
              Navigator.pop(sheet);
              ws.closeApplication(a, w);
              say(context, 'Closed. You can move it back at any time.', undo: true);
            }),
        ]),
      );
}

/// The stages as one line that turns off where the application is.
class _Track extends StatelessWidget {
  const _Track(this.a, {required this.onMove});
  final Application a;
  final ValueChanged<Stage> onMove;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, now = context.read<Workspace>().now();
    final next = a.stage.index + 1 < Stage.values.length ? Stage.values[a.stage.index + 1] : null;
    return Panel(
      color: c.panel, border: c.panel,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          for (final s in Stage.values)
            Expanded(
              child: Semantics(
                button: true, selected: s == a.stage, label: s.label, excludeSemantics: true,
                child: InkWell(
                  onTap: () => onMove(s),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(children: [
                      Expanded(child: Container(height: 3, color: s.index == 0 ? Colors.transparent : s.index <= a.stage.index ? c.flare : c.panelLine)),
                      AnimatedContainer(
                        duration: Duration(milliseconds: context.calm ? 0 : 250),
                        width: s == a.stage ? 20 : 11, height: s == a.stage ? 20 : 11,
                        decoration: BoxDecoration(color: s.index <= a.stage.index ? c.flare : c.panelLine, shape: BoxShape.circle),
                      ),
                      Expanded(child: Container(height: 3, color: s.index == 5 ? Colors.transparent : s.index < a.stage.index ? c.flare : c.panelLine)),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        Text(a.stage.label, style: context.type.headlineSmall!.copyWith(color: c.onPanel)),
        Text(daysBetween(a.since, now) == 0 ? 'Since today' : 'For ${count(daysBetween(a.since, now), 'day')}', style: context.type.bodySmall!.copyWith(color: c.panelSoft)),
        if (next != null && a.open) ...[const SizedBox(height: 14), FilledButton(onPressed: () => onMove(next), child: Text('Move to ${next.label}'))],
        if (!a.open) ...[const SizedBox(height: 14), FilledButton(onPressed: () => onMove(a.stage), child: const Text('Open it again'))],
      ]),
    );
  }
}
