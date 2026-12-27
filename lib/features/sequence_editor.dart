import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/sample_workspace.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

class _Draft {
  _Draft(SequenceStep s) : channel = s.channel, wait = s.wait, subject = TextEditingController(text: s.subject), body = TextEditingController(text: s.body);
  Channel channel;
  int wait;
  final TextEditingController subject, body;
  SequenceStep get step => SequenceStep(channel, wait, subject: channel == Channel.email ? subject.text.trim() : '', body: body.text.trim());
  void dispose() {
    subject.dispose();
    body.dispose();
  }
}

class SequenceEditor extends StatefulWidget {
  const SequenceEditor({super.key, this.id});
  final String? id;
  @override
  State<SequenceEditor> createState() => _SequenceEditorState();
}

class _SequenceEditorState extends State<SequenceEditor> {
  late final _old = context.read<Workspace>().sequence(widget.id);
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _steps = [for (final s in _old?.steps ?? starterSteps) _Draft(s)];
  final _gone = <_Draft>[];

  @override
  void dispose() {
    _name.dispose();
    for (final s in [..._steps, ..._gone]) {
      s.dispose();
    }
    super.dispose();
  }

  void _save() {
    final ws = context.read<Workspace>(), steps = [for (final s in _steps) s.step], old = ws.sequence(widget.id);
    final blank = steps.indexWhere((s) => s.body.isEmpty || (s.channel == Channel.email && s.subject.isEmpty));
    if (_name.text.trim().isEmpty) return say(context, 'Give the sequence a name');
    if (blank >= 0) return say(context, 'Step ${blank + 1} is still empty');
    if (old != null) {
      ws.saveSequence(old, _name.text, steps);
      context.pop();
    } else {
      final s = ws.addSequence(_name.text, steps);
      context.pushReplacement('/sequence/${s.id}');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, title: Text(widget.id == null ? 'New sequence' : 'Edit sequence'), actions: [
          Padding(padding: const EdgeInsets.only(right: 12), child: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(48, 42)), onPressed: _save, child: const Text('Save'))),
        ]),
        body: PageBody(children: [
          TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 10),
          Text('Use {first}, {company}, {title}, {field}, {role} and {me}. They are filled in for each person.', style: context.type.bodySmall),
          const SizedBox(height: 16),
          for (final (i, s) in _steps.indexed)
            Padding(
              key: ObjectKey(s),
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                padding: const EdgeInsets.fromLTRB(14, 6, 8, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text('Step ${i + 1}', style: context.type.titleMedium)),
                    IconButton(tooltip: 'Move up', onPressed: i == 0 ? null : () => setState(() => _steps.insert(i - 1, _steps.removeAt(i))), icon: const Icon(Icons.arrow_upward_rounded, size: 19)),
                    IconButton(tooltip: 'Move down', onPressed: i == _steps.length - 1 ? null : () => setState(() => _steps.insert(i + 1, _steps.removeAt(i))), icon: const Icon(Icons.arrow_downward_rounded, size: 19)),
                    IconButton(tooltip: 'Delete step', onPressed: _steps.length == 1 ? null : () => setState(() => _gone.add(_steps.removeAt(i))), icon: const Icon(Icons.delete_outline_rounded, size: 20)),
                  ]),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Wrap(spacing: 8, runSpacing: 8, children: [for (final c in Channel.values) Pick(c.label, icon: channelIcon(c), on: s.channel == c, onTap: () => setState(() => s.channel = c))]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(child: Text(i == 0 ? 'Start after' : 'Wait', style: context.type.bodyMedium)),
                        IconButton(tooltip: 'One day less', onPressed: s.wait == 0 ? null : () => setState(() => s.wait--), icon: const Icon(Icons.remove_rounded)),
                        SizedBox(width: 58, child: Text(count(s.wait, 'day'), textAlign: TextAlign.center, style: context.type.labelLarge)),
                        IconButton(tooltip: 'One day more', onPressed: s.wait == 30 ? null : () => setState(() => s.wait++), icon: const Icon(Icons.add_rounded)),
                      ]),
                      if (s.channel == Channel.email) ...[TextField(controller: s.subject, decoration: const InputDecoration(labelText: 'Subject')), const SizedBox(height: 10)],
                      TextField(
                          controller: s.body, minLines: 3, maxLines: 12, textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: switch (s.channel) { Channel.email => 'Message', Channel.call => 'What to ask', Channel.network => 'Note', Channel.action => 'What to do' }, alignLabelWithHint: true)),
                    ]),
                  ),
                ]),
              ),
            ),
          OutlinedButton.icon(onPressed: () => setState(() => _steps.add(_Draft(const SequenceStep(Channel.email, 3)))), icon: const Icon(Icons.add_rounded), label: const Text('Add a step')),
        ]),
      );
}
