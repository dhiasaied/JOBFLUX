// Things several pages can do: add to a list, enrol, finish a task.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';

String taskTitle(Workspace ws, Task t) {
  final p = ws.person(t.personId);
  if (t.sequenceId == null || p == null) return t.title;
  return switch (t.channel) {
    Channel.email => 'Email ${p.name}',
    Channel.call => 'Call ${p.name}',
    Channel.network => 'Send ${p.name} a LinkedIn note',
    Channel.action => ws.fillFor(ws.sequence(t.sequenceId)?.steps.elementAtOrNull(t.step ?? 0)?.body ?? t.title, p),
  };
}

/// Opens the right tool for a task.
void startTask(BuildContext context, Task t) {
  final p = context.read<Workspace>().person(t.personId);
  switch (t.channel) {
    case Channel.email when p != null: context.push('/write?person=${p.id}&task=${t.id}');
    case Channel.call when p != null: context.push('/call?person=${p.id}&task=${t.id}');
    default: showTask(context, t);
  }
}

void showTask(BuildContext context, Task t) {
  final ws = context.read<Workspace>(), p = ws.person(t.personId);
  final step = ws.sequence(t.sequenceId)?.steps.elementAtOrNull(t.step ?? 0);
  final note = t.channel == Channel.network && p != null ? ws.fillFor(step?.body ?? '', p) : '';
  openSheet<void>(context, taskTitle(ws, t), (sheet) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${t.channel.label} · ${relativeDay(t.due, ws.now())}', style: sheet.type.bodySmall),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 14),
          Panel(color: sheet.jf.sunken, border: sheet.jf.sunken, child: SelectableText(note, style: sheet.type.bodyMedium)),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => copyText(context, note, 'Note'), icon: const Icon(Icons.copy_rounded, size: 18), label: const Text('Copy the note')),
        ],
        if (p != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(sheet);
                context.push('/person/${p.id}');
              },
              icon: const Icon(Icons.person_outline_rounded, size: 18), label: Text('Open ${p.first}\'s page')),
        ],
        const SizedBox(height: 10),
        FilledButton(
            onPressed: () {
              Navigator.pop(sheet);
              finishTask(context, t);
            },
            child: const Text('Mark as done')),
        const SizedBox(height: 4),
        Row(children: [
          for (final (label, days) in const [('Tomorrow', 1), ('In 3 days', 3), ('Next week', 7)])
            Expanded(
                child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () {
                      Navigator.pop(sheet);
                      ws.snooze(t, days);
                      say(context, 'Moved to ${relativeDay(t.due, ws.now()).toLowerCase()}', undo: true);
                    },
                    child: Text(label))),
          IconButton(
              tooltip: t.sequenceId == null ? 'Delete task' : 'Skip this step',
              onPressed: () {
                Navigator.pop(sheet);
                ws.removeTask(t);
                say(context, t.sequenceId == null ? 'Task deleted' : 'Step skipped', undo: true);
              },
              icon: Icon(t.sequenceId == null ? Icons.delete_outline_rounded : Icons.skip_next_rounded)),
        ]),
      ]));
}

void finishTask(BuildContext context, Task t) {
  final ws = context.read<Workspace>();
  HapticFeedback.lightImpact();
  final p = ws.person(t.personId);
  final s = ws.sequence(t.sequenceId);
  ws.complete(t,
      log: p == null || t.channel == Channel.network ? null : switch (t.channel) { Channel.email => 'Emailed ${p.name}', Channel.call => 'Called ${p.name}', _ => taskTitle(ws, t) });
  final next = s == null ? null : ws.tasks.where((x) => !x.done && x.sequenceId == s.id && x.personId == t.personId).firstOrNull;
  say(context, next == null ? 'Done' : 'Done. Next step ${relativeDay(next.due, ws.now()).toLowerCase()}', undo: true);
}

/// Lets the person tick the lists that [ids] belong to.
Future<void> chooseLists(BuildContext context, SearchKind kind, List<String> ids) => openSheet<void>(context, 'Add to a list', (sheet) {
      final ws = sheet.watch<Workspace>();
      final lists = ws.lists.where((l) => l.kind == kind).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (lists.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('No ${kind.label.toLowerCase()} lists yet. Make the first one.', style: sheet.type.bodySmall)),
        if (lists.isNotEmpty)
          RowGroup(children: [
            for (final l in lists)
              CheckboxListTile(
                value: ids.every(l.ids.contains),
                onChanged: (v) => ws.toggleInList(l, ids, v ?? false),
                title: Text(l.name, style: sheet.type.titleMedium),
                subtitle: Text(count(l.ids.length, 'item'), style: sheet.type.bodySmall),
                controlAffinity: ListTileControlAffinity.trailing,
              ),
          ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: () async {
              final name = await askText(sheet, 'New list', hint: 'Teams I would join tomorrow', action: 'Create list');
              if (name != null) ws.toggleInList(ws.addList(name, kind), ids, true);
            },
            icon: const Icon(Icons.add_rounded), label: const Text('New list')),
        const SizedBox(height: 10),
        FilledButton(onPressed: () => Navigator.pop(sheet), child: const Text('Close')),
      ]);
    });

Future<void> chooseSequence(BuildContext context, List<String> ids) => openSheet<void>(context, 'Add to a sequence', (sheet) {
      final ws = sheet.read<Workspace>();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (ws.sequences.isEmpty) Text('No sequences yet. Write one, then add people to it.', style: sheet.type.bodySmall),
        if (ws.sequences.isNotEmpty)
          RowGroup(children: [
            for (final s in ws.sequences)
              Line(
                title: s.name,
                sub: '${count(s.steps.length, 'step')} over ${count(s.length, 'day')}${s.active ? '' : ' · paused'}',
                end: const Icon(Icons.add_rounded),
                onTap: () {
                  final n = ws.enrol(s, ids);
                  Navigator.pop(sheet);
                  say(context, n == 0 ? (ids.length == 1 ? 'Already in ${s.name}' : 'Everyone is already in ${s.name}') : '${count(n, 'person', 'people')} added to ${s.name}');
                },
              ),
          ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(sheet);
              context.push('/sequence/new');
            },
            icon: const Icon(Icons.add_rounded), label: const Text('New sequence')),
      ]);
    });

Future<void> addTaskSheet(BuildContext context, {String? personId}) => openSheet<void>(context, 'New task', (sheet) => _TaskForm(personId));

class _TaskForm extends StatefulWidget {
  const _TaskForm(this.personId);
  final String? personId;
  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  final _text = TextEditingController();
  var _channel = Channel.action;
  var _days = 0;
  var _high = false;
  late String? _person = widget.personId;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>();
    final people = ws.people.where((p) => ws.saved.contains(p.id) || p.id == _person).toList()..sort((a, b) => a.name.compareTo(b.name));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: _text, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'What needs to happen?')),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in Channel.values) Pick(c.label, icon: channelIcon(c), on: _channel == c, onTap: () => setState(() => _channel = c)),
      ]),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (l, d) in const [('Today', 0), ('Tomorrow', 1), ('In 3 days', 3), ('Next week', 7)]) Pick(l, on: _days == d, onTap: () => setState(() => _days = d)),
      ]),
      const SizedBox(height: 14),
      DropdownButtonFormField<String?>(
        value: _person,
        isExpanded: true,
        decoration: InputDecoration(labelText: _channel == Channel.action ? 'About someone (optional)' : 'Who'),
        items: [const DropdownMenuItem(value: null, child: Text('Nobody')), for (final p in people) DropdownMenuItem(value: p.id, child: Text('${p.name}, ${ws.companyName(p)}', overflow: TextOverflow.ellipsis))],
        onChanged: (v) => setState(() => _person = v),
      ),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Priority', style: context.type.titleMedium), value: _high, onChanged: (v) => setState(() => _high = v)),
      ListenableBuilder(
        listenable: _text,
        builder: (_, __) => FilledButton(
          onPressed: _text.text.trim().isEmpty
              ? null
              : () {
                  ws.addTask(_text.text, channel: _channel, due: addDays(ws.now(), _days), personId: _person, high: _high);
                  Navigator.pop(context);
                },
          child: const Text('Add task'),
        ),
      ),
    ]);
  }
}
