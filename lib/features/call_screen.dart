import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

const outcomes = ['Talked', 'Left a message', 'No answer', 'Call back later', 'Wrong number'];

class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.personId, this.taskId});
  final String personId;
  final String? taskId;
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final _note = TextEditingController();
  Timer? _tick;
  DateTime? _from;
  var _seconds = 0;
  String? _outcome;

  @override
  void dispose() {
    _tick?.cancel();
    _note.dispose();
    super.dispose();
  }

  void _toggle() {
    final now = context.read<Workspace>().now;
    setState(() {
      if (_tick != null) {
        _tick!.cancel();
        _tick = null;
      } else {
        // Counts from the clock, so time in the phone app is included.
        _from = now().subtract(Duration(seconds: _seconds));
        _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds = now().difference(_from!).inSeconds));
      }
    });
  }

  Future<void> _dial(Person p) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri(scheme: 'tel', path: p.phone.replaceAll(' ', '')));
    } catch (_) {}
    if (!mounted) return;
    if (!ok) {
      await copyText(context, p.phone, 'No phone app here. Number');
    } else if (_tick == null) {
      _toggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), p = ws.person(widget.personId), c = context.jf;
    if (p == null) return const LostScreen(what: 'This contact');
    final open = ws.phoneOpen(p), task = ws.tasks.where((t) => t.id == widget.taskId).firstOrNull;
    final step = ws.sequence(task?.sequenceId)?.steps.elementAtOrNull(task?.step ?? 0);
    final on = _tick != null;
    return Scaffold(
      appBar: pageBar(context, backgroundColor: c.panel, foregroundColor: c.onPanel, iconTheme: IconThemeData(color: c.onPanel), title: Text('Call', style: context.type.titleLarge!.copyWith(color: c.onPanel))),
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          color: c.panel,
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
          child: Column(children: [
            Avatar(p, size: 76),
            const SizedBox(height: 14),
            Text(p.name, textAlign: TextAlign.center, style: context.type.headlineMedium!.copyWith(color: c.onPanel)),
            const SizedBox(height: 4),
            Text('${p.title} · ${ws.companyName(p)}', textAlign: TextAlign.center, style: context.type.bodyMedium!.copyWith(color: c.panelSoft)),
            const SizedBox(height: 18),
            Text(timer(_seconds), semanticsLabel: '$_seconds seconds', style: context.type.displaySmall!.copyWith(color: c.onPanel, fontSize: 46, fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 16),
            if (!open)
              FilledButton(onPressed: () => ws.reveal(p, phone: true) ? null : say(context, 'Your monthly budget is used up. Change it in Settings.'), child: Text('Show the number (uses 2 of ${ws.left})'))
            else if (p.phone.isEmpty)
              Text('No phone number for this contact yet.', style: context.type.bodyMedium!.copyWith(color: c.panelSoft))
            else
              Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(onPressed: () => _dial(p), icon: const Icon(Icons.call_rounded, size: 20), label: Text(p.phone)),
                OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(backgroundColor: c.panel, foregroundColor: c.onPanel, side: BorderSide(color: c.panelLine)),
                    onPressed: _toggle, icon: Icon(on ? Icons.pause_rounded : Icons.timer_outlined, size: 20), label: Text(on ? 'Stop timer' : 'Start timer')),
              ]),
          ]),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 6, 18, 28 + MediaQuery.paddingOf(context).bottom),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (step != null && step.body.isNotEmpty) ...[const SectionTitle('What to ask', top: 18), Text(ws.fillFor(step.body, p), style: context.type.bodyLarge)],
                const SectionTitle('How did it go?', top: 18),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final o in outcomes) Pick(o, on: _outcome == o, onTap: () => setState(() => _outcome = o))]),
                const SizedBox(height: 14),
                TextField(controller: _note, minLines: 3, maxLines: 8, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Notes while you talk')),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _outcome == null
                      ? null
                      : () {
                          _tick?.cancel();
                          final again = _outcome == 'Call back later' && task != null;
                          ws.logCall(p, outcome: _outcome!, seconds: _seconds, note: _note.text, task: task, again: again);
                          context.canPop() ? context.pop() : context.go('/');
                          say(context, again ? 'Call saved. The task moves to tomorrow.' : 'Call saved', undo: true);
                        },
                  child: const Text('Save call'),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
