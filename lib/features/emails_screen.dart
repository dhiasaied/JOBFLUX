import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

enum _Box { drafts, sent, replied }

class EmailsScreen extends StatefulWidget {
  const EmailsScreen({super.key});
  @override
  State<EmailsScreen> createState() => _EmailsScreenState();
}

class _EmailsScreenState extends State<EmailsScreen> {
  var _box = _Box.sent;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    List<Mail> of(_Box b) => ws.mails.where((m) => switch (b) { _Box.drafts => !m.sent, _Box.sent => m.sent && m.repliedAt == null, _Box.replied => m.repliedAt != null }).toList()..sort((a, b) => b.at.compareTo(a.at));
    final list = of(_box);
    return Scaffold(
      appBar: pageBar(context, title: const Text('Emails'), actions: [IconButton(tooltip: 'Write an email', onPressed: () => context.push('/write'), icon: const Icon(Icons.edit_outlined)), const SizedBox(width: 6)]),
      body: PageBody(children: [
        Segments(items: {_Box.drafts: 'Drafts ${of(_Box.drafts).length}', _Box.sent: 'Waiting ${of(_Box.sent).length}', _Box.replied: 'Replied ${of(_Box.replied).length}'}, value: _box, onChanged: (v) => setState(() => _box = v)),
        const SizedBox(height: 16),
        if (list.isEmpty)
          switch (_box) {
            _Box.drafts => Empty('No drafts', 'Emails you start and save wait here.', icon: Icons.drafts_outlined, action: 'Write an email', onAction: () => context.push('/write')),
            _Box.sent => const Empty('Nobody owes you an answer', 'Emails you mark as sent stay here until a reply comes.', icon: Icons.outgoing_mail),
            _Box.replied => const Empty('No replies yet', 'When someone answers, open the email and mark it as replied. Their sequence stops by itself.', icon: Icons.mark_email_read_outlined),
          }
        else
          RowGroup(children: [
            for (final m in list)
              if (ws.person(m.personId) case final p?)
                Line(
                  lead: Avatar(p), title: m.subject.isEmpty ? 'No subject' : m.subject, sub: p.name,
                  end: Text(relativeDay(m.repliedAt ?? m.at, ws.now()), style: context.type.labelSmall),
                  onTap: () => m.sent ? _open(context, ws, m, p) : context.push('/write?mail=${m.id}'),
                ),
          ]),
      ]),
    );
  }

  void _open(BuildContext context, Workspace ws, Mail m, Person p) => openSheet<void>(
        context, m.subject,
        (sheet) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('To ${p.name}, ${relativeDay(m.at, ws.now()).toLowerCase()}', style: sheet.type.bodySmall),
          const SizedBox(height: 14),
          SelectableText(m.body, style: sheet.type.bodyLarge),
          const SizedBox(height: 20),
          if (m.repliedAt == null) ...[
            FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheet);
                  ws.markReplied(m);
                  setState(() => _box = _Box.replied);
                  say(context, '${p.first} replied. Their sequence has stopped.', undo: true);
                },
                icon: const Icon(Icons.reply_rounded, size: 19), label: const Text('They replied')),
            const SizedBox(height: 8),
          ],
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheet);
                      context.push('/person/${p.id}');
                    },
                    child: Text('Open ${p.first}\'s page', overflow: TextOverflow.ellipsis))),
            const SizedBox(width: 8),
            IconButton(
                tooltip: 'Delete email',
                onPressed: () {
                  Navigator.pop(sheet);
                  ws.removeMail(m);
                  say(context, 'Email deleted', undo: true);
                },
                icon: const Icon(Icons.delete_outline_rounded)),
          ]),
        ]),
      );
}
