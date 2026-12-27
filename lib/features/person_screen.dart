import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'shell.dart';
import 'tiles.dart';

class PersonScreen extends StatefulWidget {
  const PersonScreen(this.id, {super.key});
  final String id;
  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  var _why = false;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), p = ws.person(widget.id);
    if (p == null) return const LostScreen(what: 'This contact');
    final c = context.jf, company = ws.company(p.companyId), score = ws.personScore(p);
    final running = [for (final s in ws.sequences) for (final e in s.people) if (e.personId == p.id) (s, e)];
    final jobs = ws.jobsAt(p.companyId);
    return Scaffold(
      appBar: pageBar(context, actions: [
        IconButton(
          tooltip: ws.saved.contains(p.id) ? 'Remove from saved' : 'Save contact',
          onPressed: () => ws.toggleSaved(p),
          icon: Icon(ws.saved.contains(p.id) ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded, color: ws.saved.contains(p.id) ? c.flareText : c.text),
        ),
        PopupMenuButton<String>(
          tooltip: 'More',
          onSelected: (v) async {
            if (v == 'task') await addTaskSheet(context, personId: p.id);
            if (v == 'delete' && context.mounted) {
              context.pop();
              ws.removePerson(p);
              say(context, '${p.name} deleted', undo: true);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'task', child: Text('Add a task')),
            if (p.mine) const PopupMenuItem(value: 'delete', child: Text('Delete contact')),
          ],
        ),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Avatar(p, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(p.name, style: context.type.headlineMedium)),
              const SizedBox(height: 5),
              Text([p.title, ws.companyName(p)].where((s) => s.isNotEmpty).join(' at '), style: context.type.bodyLarge!.copyWith(height: 1.3)),
              if (p.city.isNotEmpty) Text(p.city, style: context.type.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Panel(
          onTap: () => setState(() => _why = !_why),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: ScoreBadge(score, word: true)),
              Text(_why ? 'Hide' : 'Why', style: context.type.labelMedium),
              Icon(_why ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20),
            ]),
            if (_why) ScoreReasons(score),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(children: [
            _Quick(Icons.playlist_add_rounded, 'Add to list', () => chooseLists(context, SearchKind.people, [p.id])),
            _Quick(Icons.send_outlined, 'Add to sequence', () => chooseSequence(context, [p.id])),
            _Quick(Icons.edit_outlined, 'Write email', () => context.push('/write?person=${p.id}')),
          ]),
        ),
        const SizedBox(height: 10),
        RowGroup(children: [
          RevealRow(person: p, phone: false),
          RevealRow(person: p, phone: true),
        ]),
        if (running.isNotEmpty) ...[
          const SectionTitle('Sequences'),
          RowGroup(children: [
            for (final (s, e) in running)
              Line(
                onTap: () => context.push('/sequence/${s.id}'),
                lead: Icon(Icons.send_outlined, color: c.soft, size: 20),
                title: s.name,
                sub: e.state == EnrolState.active ? 'Step ${e.step + 1} of ${s.steps.length}' : e.state.label,
                end: const Icon(Icons.chevron_right_rounded),
              ),
          ]),
        ],
        if (company != null) ...[
          const SectionTitle('Company'),
          RowGroup(children: [CompanyTile(company)]),
          if (jobs.isNotEmpty) ...[
            const SectionTitle('Open jobs there'),
            RowGroup(children: [for (final j in jobs) JobTile(j)]),
          ],
        ],
        SectionTitle('Notes and history', action: 'Add note', onAction: () async {
          final t = await askText(context, 'Note about ${p.first}', hint: 'What should you remember?', lines: 3);
          if (t != null) ws.addNote(t, personId: p.id);
        }),
        Timeline(ws.historyOf(personId: p.id)),
      ]),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: context.jf.tint, shape: BoxShape.circle), child: Icon(icon, size: 21)),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: context.type.labelMedium!.copyWith(height: 1.2)),
            ]),
          ),
        ),
      );
}

/// A hidden contact detail. Opening it spends from the monthly budget and the
/// letters fall into place.
class RevealRow extends StatefulWidget {
  const RevealRow({super.key, required this.person, required this.phone});
  final Person person;
  final bool phone;
  @override
  State<RevealRow> createState() => _RevealRowState();
}

class _RevealRowState extends State<RevealRow> with SingleTickerProviderStateMixin {
  late final AnimationController _a;

  @override
  void initState() {
    super.initState();
    _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 650), value: 1);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  String _mix(String s, double t) {
    const pool = 'abcdefghkmnoprstuvwxyz0123456789';
    final done = (s.length * t).floor(), tick = (t * 24).floor();
    return [for (var i = 0; i < s.length; i++) i < done || '@. +'.contains(s[i]) ? s[i] : pool[(i * 7 + tick * 11) % pool.length]].join();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), p = widget.person, phone = widget.phone, c = context.jf;
    final open = phone ? ws.phoneOpen(p) : ws.emailOpen(p), value = phone ? p.phone : p.email, what = phone ? 'Phone' : 'Email', cost = phone ? 2 : 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      child: Row(children: [
        Icon(phone ? Icons.call_outlined : Icons.mail_outline_rounded, size: 21, color: open && value.isNotEmpty ? c.good : c.soft),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!open)
              Text('$what hidden', style: context.type.titleMedium)
            else if (value.isEmpty)
              Text('No ${what.toLowerCase()} yet', style: context.type.bodyMedium!.copyWith(color: c.soft))
            else
              AnimatedBuilder(
                  animation: _a,
                  builder: (_, __) => Semantics(
                      label: value, excludeSemantics: true, child: Text(_mix(value, _a.value), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.titleMedium))),
            Text(open ? (p.mine ? 'Added by you' : 'Work ${what.toLowerCase()}') : 'Uses $cost of ${ws.left} left this month', style: context.type.bodySmall),
          ]),
        ),
        if (!open)
          TextButton(
            style: TextButton.styleFrom(backgroundColor: c.flareTint, padding: const EdgeInsets.symmetric(horizontal: 14), minimumSize: const Size(48, 44)),
            onPressed: () {
              if (!ws.reveal(p, phone: phone)) {
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(SnackBar(content: const Text('Your monthly budget is used up'), action: SnackBarAction(label: 'Change it', onPressed: () => context.push('/settings'))));
                return;
              }
              HapticFeedback.selectionClick();
              if (!context.calm) _a.forward(from: 0);
            },
            child: const Text('Show'),
          )
        else if (value.isNotEmpty) ...[
          IconButton(tooltip: 'Copy ${what.toLowerCase()}', onPressed: () => copyText(context, value, what), icon: const Icon(Icons.copy_rounded, size: 19)),
          IconButton(
              tooltip: phone ? 'Call' : 'Write',
              onPressed: () => context.push(phone ? '/call?person=${p.id}' : '/write?person=${p.id}'),
              icon: Icon(phone ? Icons.call_rounded : Icons.arrow_forward_rounded, size: 20)),
        ],
      ]),
    );
  }
}
