import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

class AutomationsScreen extends StatelessWidget {
  const AutomationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf;
    void add() => openSheet<void>(context, 'New automation', (_) => const _RuleForm());
    return Scaffold(
      appBar: pageBar(context, title: const Text('Automations'), actions: [IconButton(tooltip: 'New automation', onPressed: add, icon: const Icon(Icons.add_rounded, size: 27)), const SizedBox(width: 6)]),
      body: PageBody(children: [
        if (ws.automations.isEmpty) Empty('Let the small things happen by themselves', 'For example: when an application reaches Applied, create a follow-up to-do five days later.', icon: Icons.bolt_outlined, action: 'New automation', onAction: add),
        for (final a in ws.automations)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('When', style: context.type.bodySmall)),
                  IconButton(
                      tooltip: 'Delete automation',
                      onPressed: () {
                        ws.removeAutomation(a);
                        say(context, 'Automation deleted', undo: true);
                      },
                      icon: Icon(Icons.delete_outline_rounded, size: 20, color: c.soft)),
                  Semantics(label: a.trigger.label, child: Switch(value: a.on, onChanged: (v) => ws.setAutomation(a, v))),
                ]),
                Text(a.trigger.label, style: context.type.titleMedium),
                const SizedBox(height: 10),
                Text('Then', style: context.type.bodySmall),
                const SizedBox(height: 2),
                Text(_effect(ws, a), style: context.type.titleMedium),
                const SizedBox(height: 10),
                Tag('Ran ${count(a.runs, 'time')}'),
              ]),
            ),
          ),
      ]),
    );
  }

  static String _effect(Workspace ws, Automation a) => switch (a.effect) {
        Effect.task => 'Create the to-do "${a.target.replaceAll('{role}', 'the role').replaceAll('{company}', 'the company').replaceAll('{first}', 'the contact')}" ${a.wait == 0 ? 'for the same day' : 'for ${count(a.wait, 'day')} later'}',
        Effect.list => 'Add the contact to the list ${ws.list(a.target)?.name ?? '(deleted)'}',
        Effect.sequence => 'Add the contact to the sequence ${ws.sequence(a.target)?.name ?? '(deleted)'}',
      };
}

class _RuleForm extends StatefulWidget {
  const _RuleForm();
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  final _text = TextEditingController();
  var _trigger = Trigger.reachedApplied;
  var _effect = Effect.task;
  var _wait = 3;
  String? _target;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>();
    final options = _effect == Effect.list ? {for (final l in ws.lists.where((l) => l.kind == SearchKind.people)) l.id: l.name} : {for (final s in ws.sequences) s.id: s.name};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<Trigger>(value: _trigger, isExpanded: true, decoration: const InputDecoration(labelText: 'When'), items: [for (final t in Trigger.values) DropdownMenuItem(value: t, child: Text(t.label))], onChanged: (v) => setState(() => _trigger = v!)),
      const SizedBox(height: 12),
      DropdownButtonFormField<Effect>(
          value: _effect, isExpanded: true, decoration: const InputDecoration(labelText: 'Then'), items: [for (final t in Effect.values) DropdownMenuItem(value: t, child: Text(t.label))],
          onChanged: (v) => setState(() {
                _effect = v!;
                _target = null;
              })),
      const SizedBox(height: 12),
      if (_effect == Effect.task) ...[
        TextField(controller: _text, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'To-do', hintText: 'Follow up with {company}')),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final (l, d) in const [('Same day', 0), ('Next day', 1), ('3 days later', 3), ('A week later', 7)]) Pick(l, on: _wait == d, onTap: () => setState(() => _wait = d))]),
      ] else if (options.isEmpty)
        Text(_effect == Effect.list ? 'Make a list of people first.' : 'Make a sequence first.', style: context.type.bodySmall)
      else
        Wrap(spacing: 8, runSpacing: 8, children: [for (final e in options.entries) Pick(e.value, on: _target == e.key, onTap: () => setState(() => _target = e.key))]),
      const SizedBox(height: 16),
      ListenableBuilder(
        listenable: _text,
        builder: (_, __) => FilledButton(
          onPressed: (_effect == Effect.task ? _text.text.trim().isEmpty : _target == null)
              ? null
              : () {
                  ws.addAutomation(trigger: _trigger, effect: _effect, target: _effect == Effect.task ? _text.text.trim() : _target!, wait: _effect == Effect.task ? _wait : 0);
                  Navigator.pop(context);
                },
          child: const Text('Create automation'),
        ),
      ),
    ]);
  }
}
