import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/writer.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'contacts_sheets.dart';
import 'shell.dart';

class WriteScreen extends StatefulWidget {
  const WriteScreen({super.key, this.personId, this.taskId, this.mailId, this.jobId});
  final String? personId, taskId, mailId, jobId;
  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final _subject = TextEditingController(), _body = TextEditingController();
  String? _mailId, _personId;
  late MailGoal _goal = widget.jobId != null ? MailGoal.role : MailGoal.intro;
  var _tone = Tone.warm;
  var _short = false;

  /// The last text made by the draft tool. Typed changes are never replaced
  /// without asking.
  String _made = '';

  @override
  void initState() {
    super.initState();
    final ws = context.read<Workspace>();
    final m = ws.mails.where((m) => m.id == widget.mailId).firstOrNull;
    final t = ws.tasks.where((t) => t.id == widget.taskId).firstOrNull;
    _personId = m?.personId ?? widget.personId;
    final p = ws.person(_personId);
    if (m != null) {
      _mailId = m.id;
      _subject.text = m.subject;
      _body.text = m.body;
    } else if (p != null) {
      final step = ws.sequence(t?.sequenceId)?.steps.elementAtOrNull(t?.step ?? 0);
      final kept = t?.sequenceId == null ? null : ws.mails.where((m) => !m.sent && m.personId == p.id && m.sequenceId == t!.sequenceId && m.step == t.step).firstOrNull;
      if (kept != null) {
        _mailId = kept.id;
        _subject.text = kept.subject;
        _body.text = kept.body;
      } else if (step != null && step.channel == Channel.email) {
        _subject.text = ws.fillFor(step.subject, p);
        _body.text = ws.fillFor(step.body, p);
        _made = _body.text;
      } else {
        _write(ws, p);
      }
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  void _write(Workspace ws, Person p) {
    final job = ws.job(widget.jobId);
    final skills = ws.goal.skills.take(3).toList();
    final list = skills.length < 2 ? skills.join() : '${skills.sublist(0, skills.length - 1).join(', ')} and ${skills.last}';
    final (s, b) = draft(goal: _goal, tone: _tone, short: _short, skills: list);
    _subject.text = ws.fillFor(s, p, role: job?.title);
    _body.text = _made = ws.fillFor(b, p, role: job?.title);
  }

  Future<void> _change(VoidCallback set) async {
    final ws = context.read<Workspace>(), p = ws.person(_personId)!;
    if (_body.text.trim().isNotEmpty && _body.text != _made && !await confirm(context, 'Replace your text?', 'You changed this email. A new draft would replace what you wrote.', 'Replace')) return;
    if (!mounted) return;
    setState(() {
      set();
      _write(ws, p);
    });
  }

  Mail _keep() {
    final ws = context.read<Workspace>();
    final m = ws.saveDraft(
        mail: ws.mails.where((m) => m.id == _mailId).firstOrNull, personId: _personId!, subject: _subject.text.trim(), body: _body.text,
        task: ws.tasks.where((t) => t.id == widget.taskId && t.sequenceId != null).firstOrNull);
    _mailId = m.id;
    return m;
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/emails');

  Future<void> _send(Workspace ws, Person p) async {
    final m = _keep();
    String q(String s) => Uri.encodeComponent(s.replaceAll('\n', '\r\n'));
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse('mailto:${Uri.encodeComponent(p.email).replaceAll('%40', '@')}?subject=${q(m.subject)}&body=${q(m.body)}'));
    } catch (_) {}
    if (!mounted) return;
    await openSheet<void>(
      context, opened ? 'Did you send it?' : 'No mail app opened',
      (sheet) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
            opened ? 'JOBFLUX cannot see your mail app, so tell it when the email is on its way.' : 'Copy the text and send it from the mail service you use, then come back and mark it as sent.',
            style: sheet.type.bodyMedium),
        const SizedBox(height: 16),
        if (!opened) ...[
          OutlinedButton.icon(onPressed: () => copyText(sheet, '${m.subject}\n\n${m.body}', 'Email'), icon: const Icon(Icons.copy_rounded, size: 18), label: const Text('Copy subject and text')),
          const SizedBox(height: 10),
        ],
        FilledButton(
            onPressed: () {
              Navigator.pop(sheet);
              ws.markSent(m, task: ws.tasks.where((t) => t.id == widget.taskId).firstOrNull);
              _leave();
              say(context, 'Marked as sent to ${p.first}', undo: true);
            },
            child: const Text('Yes, mark as sent')),
        TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('Not yet, keep the draft')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), p = ws.person(_personId), c = context.jf;
    if (p == null) {
      final saved = ws.people.where((p) => ws.saved.contains(p.id)).toList();
      return Scaffold(
        appBar: pageBar(context, title: const Text('Write to')),
        body: PageBody(children: [
          if (saved.isEmpty) Empty('Save someone first', 'Find a person in Search and save them, then write to them here.', action: 'Find people', onAction: () => context.go('/search')),
          if (saved.isNotEmpty)
            RowGroup(children: [
              for (final x in saved)
                Line(lead: Avatar(x), title: x.name, sub: '${x.title} · ${ws.companyName(x)}', onTap: () => setState(() {
                      _personId = x.id;
                      _write(ws, x);
                    })),
            ]),
        ]),
      );
    }
    final open = ws.emailOpen(p);
    return Scaffold(
      appBar: pageBar(context, title: const Text('Email'), actions: [
        TextButton(
            onPressed: () {
              _keep();
              _leave();
              say(context, 'Draft saved');
            },
            child: const Text('Save draft')),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        RowGroup(children: [
          Line(lead: Avatar(p), title: p.name, sub: '${p.title} · ${ws.companyName(p)}'),
          if (!open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
              child: Row(children: [
                Expanded(child: Text('Email hidden. Showing it uses 1 of ${ws.left}.', style: context.type.bodySmall)),
                TextButton(onPressed: () => ws.reveal(p) ? null : say(context, 'Your monthly budget is used up. Change it in Settings.'), child: const Text('Show')),
              ]),
            )
          else if (p.email.isEmpty)
            Padding(padding: const EdgeInsets.all(14), child: Text('No email address for this contact yet.', style: context.type.bodySmall)),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PopupMenuButton<MailGoal>(
            tooltip: 'What is this email for?',
            onSelected: (g) => _change(() => _goal = g),
            itemBuilder: (_) => [for (final g in MailGoal.values) PopupMenuItem(value: g, child: Text(g.label))],
            child: IgnorePointer(child: Pick(_goal.label, icon: Icons.edit_note_rounded, on: true, onTap: () {})),
          ),
          for (final t in Tone.values) Pick(t.label, on: _tone == t, onTap: _tone == t ? null : () => _change(() => _tone = t)),
          Pick('Short', on: _short, onTap: () => _change(() => _short = !_short)),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _subject, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Subject')),
        const SizedBox(height: 12),
        TextField(controller: _body, minLines: 10, maxLines: null, textCapitalization: TextCapitalization.sentences, style: context.type.bodyLarge, decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true)),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: Listenable.merge([_subject, _body]),
          builder: (context, _) {
            final g = gaps('${_subject.text} ${_body.text}'), words = _body.text.trim().isEmpty ? 0 : _body.text.trim().split(RegExp(r'\s+')).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (g.isNotEmpty)
                Panel(
                  color: c.warnTint, border: c.warnTint, padding: const EdgeInsets.all(14),
                  child: Text('Only you can fill in: ${g.join(', ')}', style: context.type.bodyMedium),
                )
              else
                Text('$words words${words > 120 ? '. Shorter emails are easier to answer.' : ''}', style: context.type.bodySmall),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: open && validEmail(p.email) && g.isEmpty && _subject.text.trim().isNotEmpty && words > 0 ? () => _send(ws, p) : null,
                icon: const Icon(Icons.open_in_new_rounded, size: 19), label: const Text('Open in my mail app'),
              ),
            ]);
          },
        ),
      ]),
    );
  }
}
