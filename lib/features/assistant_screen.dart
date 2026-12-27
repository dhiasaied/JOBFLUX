import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/assistant.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'search_screen.dart';
import 'tiles.dart';
import 'shell.dart';

const _ideas = ['Remote Flutter jobs over 45k', 'Recruiters in Berlin', 'Healthcare companies hiring in London', 'What should I do today?', 'How is my pipeline?', 'Remind me to update my CV tomorrow'];

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.first});
  final String? first;
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _text = TextEditingController(), _scroll = ScrollController();
  final _talk = <(String, Ask)>[];

  @override
  void initState() {
    super.initState();
    final q = widget.first;
    if (q != null && q.trim().isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _ask(q));
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String q) {
    if (q.trim().isEmpty || !mounted) return;
    final ws = context.read<Workspace>();
    final a = understand(q, people: ws.people, cities: ws.directory.cities, industries: ws.directory.industries, skills: ws.directory.skills);
    if (a is AskTask) ws.addTask(a.title, due: addDays(ws.now(), a.days));
    setState(() => _talk.add((q.trim(), a)));
    _text.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    return Scaffold(
      appBar: pageBar(context, title: const Text('Assistant')),
      body: Column(children: [
        Expanded(
          child: PageBody(controller: _scroll, children: [
            if (_talk.isEmpty) ...[
              const SizedBox(height: 12),
              const FluxMark(size: 44),
              const SizedBox(height: 16),
              Text('Say it in your own words', style: context.type.headlineMedium),
              const SizedBox(height: 8),
              Text('The assistant reads your sentence with simple rules on this device and turns it into a search or an action.', style: context.type.bodyLarge!.copyWith(color: c.soft)),
              const SizedBox(height: 20),
              RowGroup(children: [for (final i in _ideas) Line(title: i, end: const Icon(Icons.north_west_rounded, size: 18), onTap: () => _ask(i))]),
            ],
            for (final (q, a) in _talk) ...[
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(top: 16, left: 48, bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(12)),
                  child: Text(q, style: context.type.bodyLarge!.copyWith(color: c.onPanel)),
                ),
              ),
              _Answer(a),
            ],
          ]),
        ),
        Material(
          color: c.surface,
          child: Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                    child: Row(children: [
                      Expanded(child: TextField(controller: _text, onSubmitted: _ask, textInputAction: TextInputAction.send, decoration: const InputDecoration(hintText: 'Remote design jobs in Lisbon'))),
                      const SizedBox(width: 8),
                      IconButton.filled(
                          tooltip: 'Ask', style: IconButton.styleFrom(backgroundColor: c.flare, foregroundColor: c.onFlare, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius))),
                          onPressed: () => _ask(_text.text), icon: const Icon(Icons.arrow_upward_rounded)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer(this.a);
  final Ask a;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), type = context.type;
    Widget body(String text, [List<Widget> more = const []]) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(text, style: type.bodyLarge),
          for (final w in more) Padding(padding: const EdgeInsets.only(top: 12), child: w),
        ]);
    switch (a) {
      case AskSearch(:final kind, :final query, :final read):
        final (n, rows) = switch (kind) {
          SearchKind.people => () {
              final r = ws.findPeople(query);
              return (r.length, <Widget>[for (final x in r.take(4)) PersonTile(x)]);
            }(),
          SearchKind.companies => () {
              final r = ws.findCompanies(query);
              return (r.length, <Widget>[for (final x in r.take(4)) CompanyTile(x)]);
            }(),
          SearchKind.jobs => () {
              final r = ws.findJobs(query);
              return (r.length, <Widget>[for (final x in r.take(4)) JobTile(x)]);
            }(),
        };
        final what = switch (kind) { SearchKind.people => count(n, 'person', 'people'), SearchKind.companies => count(n, 'company', 'companies'), SearchKind.jobs => count(n, 'job') };
        return body(n == 0 ? 'Nothing matches that yet.' : 'I found $what.', [
          if (read.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [Text('Understood:', style: type.bodySmall), for (final r in read) Tag(r)]),
          if (rows.isNotEmpty) RowGroup(children: rows),
          OutlinedButton(onPressed: () => showResults(context, kind, query), child: Text(n > 4 ? 'See all $n in Search' : 'Open in Search')),
        ]);
      case AskToday():
        final due = ws.todayTasks, next = ws.upcoming.firstOrNull;
        return body(
          due.isEmpty ? 'Nothing is due today.${next == null ? '' : ' Next up: ${next.title}, ${relativeDay(next.at, ws.now()).toLowerCase()}.'}' : 'Start with these. The late and important ones come first.',
          [
            if (due.isNotEmpty) RowGroup(children: [for (final t in due.take(5)) TaskTile(t)]),
            if (due.isNotEmpty) FilledButton(onPressed: () => context.push('/queue'), child: const Text('Work through them')),
          ],
        );
      case AskPipeline():
        final open = ws.applications.where((a) => a.open).toList();
        if (open.isEmpty) return body('Your pipeline is empty. Add a job from Search to begin.');
        final quiet = open.where((a) => daysBetween(a.since, ws.now()) >= 7 && a.stage != Stage.accepted).toList();
        final parts = [for (final s in Stage.values.reversed) if (ws.inStage(s).isNotEmpty) '${ws.inStage(s).length} in ${s.label}'];
        return body('${count(open.length, 'open application')}: ${parts.join(', ')}.', [
          if (quiet.isNotEmpty) ...[
            Text('No change for a week or more:', style: type.bodyMedium),
            RowGroup(children: [for (final a in quiet) Line(lead: CompanyMark(a.company), title: a.role, sub: '${a.company} · ${a.stage.label}', onTap: () => context.push('/application/${a.id}'))]),
          ],
          OutlinedButton(onPressed: () => context.go('/pipeline'), child: const Text('Open the pipeline')),
        ]);
      case AskMail(:final personId):
        final p = ws.person(personId);
        if (p == null) return body('That contact is gone.');
        return body('Here is who you mean. I can start a draft for you to finish.', [
          RowGroup(children: [PersonTile(p)]),
          FilledButton(onPressed: () => context.push('/write?person=${p.id}'), child: Text('Draft an email to ${p.first}')),
        ]);
      case AskTask(:final title, :final days):
        return body('Added to your tasks for ${relativeDay(addDays(ws.now(), days), ws.now()).toLowerCase()}: $title', [
          OutlinedButton(onPressed: () => context.go('/tasks'), child: const Text('Open tasks')),
        ]);
      case AskUnknown():
        return body('I did not understand that. I can find people, companies and jobs, list what is due today, sum up your pipeline, start an email or add a reminder.');
    }
  }
}
