import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'shell.dart';
import 'tiles.dart';

class JobScreen extends StatelessWidget {
  const JobScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), j = ws.job(id), c = context.jf;
    if (j == null) return const LostScreen(what: 'This job');
    final co = ws.company(j.companyId)!, a = ws.applicationFor(id), score = ws.jobScore(j), who = ws.person(j.contactId);
    return Scaffold(
      appBar: pageBar(context, actions: [
        IconButton(tooltip: 'Add to a list', onPressed: () => chooseLists(context, SearchKind.jobs, [id]), icon: const Icon(Icons.playlist_add_rounded)),
        const SizedBox(width: 6),
      ]),
      bottomNavigationBar: Material(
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
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: a == null
                      ? Row(children: [
                          Expanded(child: FilledButton(onPressed: () => _add(context, ws, j, Stage.saved), child: const Text('Add to pipeline', textAlign: TextAlign.center))),
                          const SizedBox(width: 10),
                          Expanded(child: OutlinedButton(onPressed: () => _add(context, ws, j, Stage.applied), child: const Text('I already applied', textAlign: TextAlign.center))),
                        ])
                      : SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(onPressed: () => context.push('/application/${a.id}'), icon: const Icon(Icons.moving_rounded), label: Text('In your pipeline: ${a.open ? a.stage.label : 'Closed'}'))),
                ),
              ),
            ),
          ),
        ),
      ),
      body: PageBody(children: [
        Semantics(header: true, child: Text(j.title, style: context.type.headlineMedium)),
        const SizedBox(height: 14),
        RowGroup(children: [
          Line(lead: CompanyMark(co.name), title: co.name, sub: '${co.industry} · ${count(co.size, 'person', 'people')}', onTap: () => context.push('/company/${co.id}'), end: const Icon(Icons.chevron_right_rounded)),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Tag(salary(j.min, j.max), icon: Icons.payments_outlined),
          Tag('${j.mode.label}, ${j.city}', icon: Icons.place_outlined),
          Tag(j.level.label, icon: Icons.stairs_outlined),
          Tag(j.age == 1 ? 'Posted yesterday' : 'Posted ${j.age} days ago', icon: Icons.schedule_rounded),
        ]),
        const SizedBox(height: 16),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [ScoreBadge(score, word: true), ScoreReasons(score)])),
        const SectionTitle('About the job'),
        Text(j.about, style: context.type.bodyLarge),
        const SectionTitle('Skills'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in j.skills)
            ws.goal.skills.contains(s) ? Tag(s, icon: Icons.check_rounded, fill: c.goodTint, color: c.good) : Tag(s),
        ]),
        if (ws.goal.skills.isEmpty)
          Align(alignment: Alignment.centerLeft, child: TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero), onPressed: () => context.push('/goal'), child: const Text('Add your skills to see which ones match'))),
        if (who != null) ...[
          const SectionTitle('Who to talk to'),
          RowGroup(children: [PersonTile(who)]),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => context.push('/write?person=${who.id}&job=${j.id}'), icon: const Icon(Icons.edit_outlined, size: 18), label: Text('Write to ${who.first} about this job')),
        ],
      ]),
    );
  }

  void _add(BuildContext context, Workspace ws, Job j, Stage s) {
    ws.track(j, stage: s);
    say(context, s == Stage.saved ? 'Added to your pipeline' : 'Added as applied');
  }
}
