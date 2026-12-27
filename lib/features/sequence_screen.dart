import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';
import 'tiles.dart';

class SequenceScreen extends StatefulWidget {
  const SequenceScreen(this.id, {super.key});
  final String id;
  @override
  State<SequenceScreen> createState() => _SequenceScreenState();
}

class _SequenceScreenState extends State<SequenceScreen> {
  var _people = false;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), s = ws.sequence(widget.id), c = context.jf;
    if (s == null) return const LostScreen(what: 'This sequence');
    final sent = ws.mails.where((m) => m.sent && m.sequenceId == s.id).toList(), replied = s.inState(EnrolState.replied);
    return Scaffold(
      appBar: pageBar(context, actions: [
        Switch(value: s.active, onChanged: (v) => ws.setSequenceActive(s, v)),
        IconButton(tooltip: 'Edit steps', onPressed: () => context.push('/sequence/${s.id}/edit'), icon: const Icon(Icons.edit_outlined)),
        PopupMenuButton<String>(
          tooltip: 'More',
          onSelected: (_) {
            context.pop();
            ws.removeSequence(s);
            say(context, '${s.name} deleted', undo: true);
          },
          itemBuilder: (_) => const [PopupMenuItem(value: 'x', child: Text('Delete sequence'))],
        ),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Semantics(header: true, child: Text(s.name, style: context.type.headlineMedium)),
        const SizedBox(height: 4),
        Text(s.active ? 'Running · ${count(s.length, 'day')} from first to last step' : 'Paused. Its tasks are hidden until you switch it on.', style: context.type.bodyMedium!.copyWith(color: c.soft)),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Row(children: [
            for (final (n, l) in [('${s.inState(EnrolState.active)}', 'Active'), ('${sent.length}', 'Sent'), ('$replied', 'Replied'), (percent(replied, s.people.length), 'Of people')])
              Expanded(child: MergeSemantics(child: Column(children: [Text(n, style: context.type.headlineSmall), FittedBox(fit: BoxFit.scaleDown, child: Text(l, style: context.type.bodySmall))]))),
          ]),
        ),
        const SizedBox(height: 16),
        Segments(items: {false: 'Steps', true: 'People (${s.people.length})'}, value: _people, onChanged: (v) => setState(() => _people = v)),
        const SizedBox(height: 16),
        if (!_people)
          for (final (i, x) in s.steps.indexed) _Step(s, i, x, ws)
        else ...[
          OutlinedButton.icon(onPressed: () => _pick(context, ws, s), icon: const Icon(Icons.person_add_alt_1_outlined, size: 19), label: const Text('Add people')),
          const SizedBox(height: 12),
          if (s.people.isEmpty)
            Text('Nobody is here yet. Add saved contacts to start.', style: context.type.bodySmall)
          else
            RowGroup(children: [
              for (final e in s.people)
                if (ws.person(e.personId) case final p?)
                  PersonTile(p,
                      end: Row(mainAxisSize: MainAxisSize.min, children: [
                        Tag(e.state == EnrolState.active ? 'Step ${e.step + 1}' : e.state.label,
                            fill: e.state == EnrolState.replied ? c.goodTint : e.state == EnrolState.active ? c.flareTint : null, color: e.state == EnrolState.replied ? c.good : null),
                        if (e.state == EnrolState.active || e.state == EnrolState.paused)
                          PopupMenuButton<EnrolState>(
                            tooltip: 'Change',
                            onSelected: (v) {
                              ws.setEnrolment(s, e, v);
                              say(context, '${p.first} is now ${v.label.toLowerCase()}', undo: true);
                            },
                            itemBuilder: (_) => [
                              if (e.state == EnrolState.active) const PopupMenuItem(value: EnrolState.paused, child: Text('Pause')) else const PopupMenuItem(value: EnrolState.active, child: Text('Resume')),
                              const PopupMenuItem(value: EnrolState.replied, child: Text('Mark as replied')),
                              const PopupMenuItem(value: EnrolState.finished, child: Text('Finish')),
                            ],
                          ),
                      ])),
            ]),
        ],
      ]),
    );
  }

  void _pick(BuildContext context, Workspace ws, Sequence s) {
    final free = ws.people.where((p) => ws.saved.contains(p.id) && !s.people.any((e) => e.personId == p.id)).toList();
    final chosen = <String>{};
    openSheet<void>(
      context, 'Add people',
      (sheet) => StatefulBuilder(
        builder: (sheet, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (free.isEmpty)
            Text('Every saved contact is already here. Save more people from Search.', style: sheet.type.bodySmall)
          else
            RowGroup(children: [
              for (final p in free)
                CheckboxListTile(
                  value: chosen.contains(p.id),
                  onChanged: (v) => set(() => v! ? chosen.add(p.id) : chosen.remove(p.id)),
                  title: Text(p.name, style: sheet.type.titleMedium),
                  subtitle: Text(ws.companyName(p), style: sheet.type.bodySmall),
                ),
            ]),
          const SizedBox(height: 14),
          FilledButton(
              onPressed: chosen.isEmpty
                  ? null
                  : () {
                      final n = ws.enrol(s, chosen);
                      Navigator.pop(sheet);
                      say(context, '${count(n, 'person', 'people')} added');
                    },
              child: Text(chosen.isEmpty ? 'Choose people' : 'Add ${chosen.length}')),
        ]),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.s, this.i, this.x, this.ws);
  final Sequence s;
  final int i;
  final SequenceStep x;
  final Workspace ws;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, last = i == s.steps.length - 1;
    final here = [for (final e in s.people) if (e.state == EnrolState.active && e.step == i) ws.person(e.personId)].nonNulls.toList();
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          Container(
              width: 38, height: 38, decoration: BoxDecoration(color: here.isNotEmpty ? c.flare : c.tint, shape: BoxShape.circle),
              child: Icon(channelIcon(x.channel), size: 18, color: here.isNotEmpty ? c.onFlare : c.text)),
          if (!last) Expanded(child: Container(width: 3, color: c.text)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 18),
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(x.channel.label, style: context.type.titleMedium)),
                  Text(i == 0 && x.wait == 0 ? 'Straight away' : 'After ${count(x.wait, 'day')}', style: context.type.bodySmall),
                ]),
                if (x.subject.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(x.subject, style: context.type.labelLarge)),
                if (x.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(x.body.replaceAll('\n\n', ' '), maxLines: 3, overflow: TextOverflow.ellipsis, style: context.type.bodySmall)),
                if (here.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final p in here) Tag(p.name, fill: c.flareTint)]),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
