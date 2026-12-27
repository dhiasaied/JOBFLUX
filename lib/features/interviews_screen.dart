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

class InterviewTile extends StatelessWidget {
  const InterviewTile(this.i, {super.key});
  final Interview i;
  @override
  Widget build(BuildContext context) {
    final now = context.read<Workspace>().now(), done = i.prep.where((p) => p.done).length;
    return Line(
      onTap: () => context.push('/interview/${i.id}'),
      lead: Icon(switch (i.kind) { MeetKind.phone => Icons.call_outlined, MeetKind.video => Icons.videocam_outlined, MeetKind.office => Icons.place_outlined }, color: context.jf.soft),
      title: i.title,
      sub: '${relativeDay(i.at, now)} at ${clock(i.at)}${i.at.isAfter(now) ? ' · $done of ${i.prep.length} prepared' : ''}',
      end: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class InterviewsScreen extends StatelessWidget {
  const InterviewsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf, now = ws.now(), next = ws.upcoming;
    final past = ws.interviews.where((i) => !next.contains(i)).toList()..sort((a, b) => b.at.compareTo(a.at));
    return Scaffold(
      appBar: pageBar(context, title: const Text('Interviews'), actions: [IconButton(tooltip: 'Plan an interview', onPressed: () => planInterview(context), icon: const Icon(Icons.add_rounded, size: 27)), const SizedBox(width: 6)]),
      body: PageBody(children: [
        Panel(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
          child: Row(children: [
            for (var d = 0; d < 7; d++)
              Expanded(child: () {
                final day = addDays(now, d), n = next.where((i) => daysBetween(day, i.at) == 0).length;
                return Semantics(
                  label: '${longDate(day)}, ${n == 0 ? 'free' : count(n, 'interview')}', excludeSemantics: true,
                  child: Column(children: [
                    FittedBox(fit: BoxFit.scaleDown, child: Text(weekday(day), style: context.type.labelSmall)),
                    const SizedBox(height: 6),
                    Container(
                      width: 36, height: 36, alignment: Alignment.center,
                      decoration: BoxDecoration(color: n > 0 ? c.flare : d == 0 ? c.tint : Colors.transparent, shape: BoxShape.circle),
                      child: Text('${day.day}', textScaler: TextScaler.noScaling, style: context.type.labelLarge!.copyWith(color: n > 0 ? c.onFlare : c.text)),
                    ),
                  ]),
                );
              }()),
          ]),
        ),
        if (ws.interviews.isEmpty) Empty('No interview planned', 'Add the date, get a short list to prepare, and keep your notes in one place.', icon: Icons.event_outlined, action: 'Plan an interview', onAction: () => planInterview(context)),
        if (next.isNotEmpty) ...[const SectionTitle('Coming up'), RowGroup(children: [for (final i in next) InterviewTile(i)])],
        if (past.isNotEmpty) ...[const SectionTitle('Past'), RowGroup(children: [for (final i in past) InterviewTile(i)])],
      ]),
    );
  }
}

Future<void> planInterview(BuildContext context, {Application? app}) => openSheet<void>(context, 'Plan an interview', (_) => _PlanForm(app));

class _PlanForm extends StatefulWidget {
  const _PlanForm(this.app);
  final Application? app;
  @override
  State<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends State<_PlanForm> {
  late String? _app = widget.app?.id;
  late final _title = TextEditingController(text: widget.app == null ? '' : 'Interview, ${widget.app!.company}');
  var _kind = MeetKind.video;
  var _minutes = 45;
  late DateTime _at = () {
    final d = addDays(context.read<Workspace>().now(), 1);
    return DateTime(d.year, d.month, d.day, 10);
  }();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.read<Workspace>(), now = ws.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.app == null) ...[
        DropdownButtonFormField<String?>(
          value: _app, isExpanded: true,
          decoration: const InputDecoration(labelText: 'Application (optional)'),
          items: [const DropdownMenuItem(value: null, child: Text('None')), for (final a in ws.applications.where((a) => a.open)) DropdownMenuItem(value: a.id, child: Text('${a.role}, ${a.company}', overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() {
            _app = v;
            final a = ws.application(v);
            if (a != null && _title.text.trim().isEmpty) _title.text = 'Interview, ${a.company}';
          }),
        ),
        const SizedBox(height: 12),
      ],
      TextField(controller: _title, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Title')),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: _at, firstDate: dayOf(now), lastDate: addDays(now, 365));
              if (d != null) setState(() => _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute));
            },
            icon: const Icon(Icons.event_outlined, size: 18), label: Text(longDate(_at)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_at));
              if (t != null) setState(() => _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute));
            },
            icon: const Icon(Icons.schedule_rounded, size: 18), label: Text(clock(_at)),
          ),
        ),
      ]),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final k in MeetKind.values) Pick(k.label, on: _kind == k, onTap: () => setState(() => _kind = k))]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final m in const [30, 45, 60, 90]) Pick('$m min', on: _minutes == m, onTap: () => setState(() => _minutes = m))]),
      const SizedBox(height: 16),
      ListenableBuilder(
        listenable: _title,
        builder: (_, __) => FilledButton(
          onPressed: _title.text.trim().isEmpty
              ? null
              : () {
                  ws.addInterview(title: _title.text, at: _at, minutes: _minutes, kind: _kind, appId: _app, personId: ws.application(_app)?.contactId);
                  Navigator.pop(context);
                },
          child: const Text('Add interview'),
        ),
      ),
    ]);
  }
}

class InterviewScreen extends StatefulWidget {
  const InterviewScreen(this.id, {super.key});
  final String id;
  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _notes.text = context.read<Workspace>().interviews.where((i) => i.id == widget.id).firstOrNull?.notes ?? '';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), i = ws.interviews.where((i) => i.id == widget.id).firstOrNull;
    if (i == null) return const LostScreen(what: 'This interview');
    final app = ws.application(i.appId), who = ws.person(i.personId), end = i.at.add(Duration(minutes: i.minutes));
    return Scaffold(
      appBar: pageBar(context, actions: [
        IconButton(
            tooltip: 'Delete interview',
            onPressed: () {
              context.pop();
              ws.removeInterview(i);
              say(context, 'Interview deleted', undo: true);
            },
            icon: const Icon(Icons.delete_outline_rounded)),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Semantics(header: true, child: Text(i.title, style: context.type.headlineMedium)),
        const SizedBox(height: 6),
        Text('${longDate(i.at)}, ${clock(i.at)} to ${clock(end)} · ${i.kind.label}', style: context.type.bodyLarge),
        SectionTitle('Prepare', action: 'Add', onAction: () async {
          final t = await askText(context, 'One more thing to prepare', action: 'Add');
          if (t != null) ws.addPrep(i, t);
        }),
        RowGroup(children: [
          for (final p in i.prep)
            CheckboxListTile(
              value: p.done,
              onChanged: (_) => ws.togglePrep(p),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(p.text, style: context.type.bodyLarge!.copyWith(color: p.done ? context.jf.soft : null, decoration: p.done ? TextDecoration.lineThrough : null)),
            ),
        ]),
        const SectionTitle('Notes'),
        TextField(controller: _notes, minLines: 4, maxLines: null, onChanged: (v) => ws.setInterviewNotes(i, v), textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Questions to ask, names, first impressions')),
        if (who != null) ...[const SectionTitle('You will meet'), RowGroup(children: [PersonTile(who)])],
        if (app != null) ...[
          const SectionTitle('Application'),
          RowGroup(children: [Line(lead: CompanyMark(app.company), title: app.role, sub: '${app.company} · ${app.stage.label}', onTap: () => context.push('/application/${app.id}'))]),
        ],
      ]),
    );
  }
}
