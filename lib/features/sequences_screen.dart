import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

class SequencesScreen extends StatelessWidget {
  const SequencesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    return Scaffold(
      appBar: tabBar(context, 'Sequences', actions: [IconButton(tooltip: 'New sequence', onPressed: () => context.push('/sequence/new'), icon: const Icon(Icons.add_rounded, size: 27))]),
      body: PageBody(children: [
        if (ws.sequences.isEmpty)
          Empty('Write once, follow up every time', 'A sequence is a short plan of emails, calls and notes. Add people to it and each step shows up in your tasks on the right day.',
              icon: Icons.send_outlined, action: 'New sequence', onAction: () => context.push('/sequence/new'))
        else
          Padding(padding: const EdgeInsets.only(bottom: 14), child: Text('Each step becomes a task on its day. Nothing is sent without you.', style: context.type.bodyMedium!.copyWith(color: context.jf.soft))),
        for (final s in ws.sequences) Padding(padding: const EdgeInsets.only(bottom: 12), child: _Card(s)),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.s);
  final Sequence s;
  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>(), c = context.jf;
    final sent = ws.mails.where((m) => m.sent && m.sequenceId == s.id), replies = sent.where((m) => m.repliedAt != null).length;
    return Panel(
      onTap: () => context.push('/sequence/${s.id}'),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(s.name, style: context.type.titleLarge)),
          Semantics(label: '${s.name} is ${s.active ? 'running' : 'paused'}', child: Switch(value: s.active, onChanged: (v) => ws.setSequenceActive(s, v))),
        ]),
        Text('${count(s.steps.length, 'step')} over ${count(s.length, 'day')} · ${count(s.people.length, 'person', 'people')}${s.active ? '' : ' · paused'}', style: context.type.bodySmall),
        const SizedBox(height: 16),
        Padding(padding: const EdgeInsets.only(right: 6), child: StepStrip(s)),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Tag('${s.inState(EnrolState.active)} active'),
          Tag('${sent.length} sent'),
          Tag('$replies replied', fill: replies > 0 ? c.goodTint : null, color: replies > 0 ? c.good : null),
        ]),
      ]),
    );
  }
}

/// The steps in a row, spaced by their waiting time, with the number of
/// people now at each one.
class StepStrip extends StatelessWidget {
  const StepStrip(this.s, {super.key});
  final Sequence s;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    int at(int i) => s.people.where((e) => e.state == EnrolState.active && e.step == i).length;
    return Semantics(
      label: [for (final (i, x) in s.steps.indexed) '${x.channel.label}: ${at(i)} here'].join(', '),
      excludeSemantics: true,
      child: Row(children: [
        for (final (i, x) in s.steps.indexed) ...[
          if (i > 0) Expanded(flex: x.wait.clamp(1, 8), child: Container(height: 3, constraints: const BoxConstraints(minWidth: 6), color: s.active ? c.text : c.line)),
          Badge(
            isLabelVisible: at(i) > 0, label: Text('${at(i)}'), backgroundColor: c.panel, textColor: c.onPanel,
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: at(i) > 0 && s.active ? c.flare : c.tint, shape: BoxShape.circle),
              child: Icon(channelIcon(x.channel), size: 18, color: at(i) > 0 && s.active ? c.onFlare : c.text),
            ),
          ),
        ],
      ]),
    );
  }
}
