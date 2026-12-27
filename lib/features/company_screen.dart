import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'shell.dart';
import 'tiles.dart';

class CompanyScreen extends StatelessWidget {
  const CompanyScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), co = ws.company(id), c = context.jf;
    if (co == null) return const LostScreen(what: 'This company');
    final saved = ws.savedCompanies.contains(id), jobs = ws.jobsAt(id), people = ws.peopleAt(id), score = ws.companyScore(co);
    return Scaffold(
      appBar: pageBar(context, actions: [
        IconButton(tooltip: 'Add to a list', onPressed: () => chooseLists(context, SearchKind.companies, [id]), icon: const Icon(Icons.playlist_add_rounded)),
        IconButton(
            tooltip: saved ? 'Remove from saved' : 'Save company',
            onPressed: () => ws.toggleCompany(co),
            icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded, color: saved ? c.flareText : c.text)),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Row(children: [
          CompanyMark(co.name, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(co.name, style: context.type.headlineMedium)),
              const SizedBox(height: 4),
              Text('${co.industry} in ${co.city}', style: context.type.bodyLarge),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Text(co.about, style: context.type.bodyLarge),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(children: [
            for (final (v, l) in [('${co.size}', 'People'), ('${co.growth > 0 ? '+' : ''}${co.growth}%', 'In a year'), ('${co.founded}', 'Founded')])
              Expanded(child: MergeSemantics(child: Column(children: [Text(v, style: context.type.headlineSmall), Text(l, style: context.type.bodySmall)]))),
          ]),
        ),
        const SizedBox(height: 10),
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [ScoreBadge(score, word: true), ScoreReasons(score)])),
        const SectionTitle('Signals'),
        RowGroup(children: [for (final s in co.signals) Line(lead: Icon(Icons.trending_up_rounded, color: c.flareText, size: 20), title: s)]),
        const SectionTitle('Works with'),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final s in co.stack) Tag(s, fill: c.tint, color: c.on(c.tint) == Colors.white ? Colors.white : c.text)]),
        SectionTitle('Open jobs (${jobs.length})'),
        if (jobs.isEmpty) Text('No open job in the directory.', style: context.type.bodySmall) else RowGroup(children: [for (final j in jobs) JobTile(j)]),
        SectionTitle('People (${people.length})'),
        RowGroup(children: [for (final p in people) PersonTile(p)]),
      ]),
    );
  }
}
