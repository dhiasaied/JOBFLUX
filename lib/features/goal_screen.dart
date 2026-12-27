import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/scoring.dart';
import '../domain/search.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'tiles.dart';
import 'shell.dart';

class GoalScreen extends StatelessWidget {
  const GoalScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), g = ws.goal;
    final top = ws.findJobs(const Query()).take(3).toList();
    Set<T> flip<T>(Set<T> s, T v) => s.contains(v) ? ({...s}..remove(v)) : {...s, v};
    Widget group(String title, List<Widget> picks, {String? note}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(title, top: 22),
          if (note != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(note, style: context.type.bodySmall)),
          Wrap(spacing: 8, runSpacing: 8, children: picks),
        ]);
    Widget weights(String title, Map<String, String> keys) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle(title, top: 22),
          Panel(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: Column(children: [
              for (final e in keys.entries)
                Row(children: [
                  Expanded(flex: 3, child: Text(e.value, style: context.type.bodyMedium)),
                  Expanded(
                    flex: 4,
                    child: Slider(
                      value: g.weight(e.key).toDouble(), max: 3, divisions: 3,
                      label: const ['Ignore', 'A little', 'Normal', 'A lot'][g.weight(e.key)],
                      semanticFormatterCallback: (v) => '${e.value}: ${const ['ignore', 'a little', 'normal', 'a lot'][v.round()]}',
                      onChanged: (v) => ws.setGoal(g.copyWith(weights: {...g.weights, e.key: v.round()})),
                    ),
                  ),
                ]),
            ]),
          ),
        ]);
    return Scaffold(
      appBar: pageBar(context, title: const Text('Match score')),
      body: PageBody(children: [
        Text('Tell JOBFLUX what you want. Every person, company and job gets a new score from 0 to 100 as you change this.', style: context.type.bodyLarge!.copyWith(color: context.jf.soft)),
        const SectionTitle('Best jobs right now', top: 20),
        RowGroup(children: [for (final j in top) JobTile(j)]),
        group('Field', [for (final d in Dept.values) if (d != Dept.talent) Pick(d.label, on: g.dept == d, onTap: () => ws.setGoal(g.copyWith(dept: d)))]),
        group('Level', [for (final l in JobLevel.values) Pick(l.label, on: g.level == l, onTap: () => ws.setGoal(g.copyWith(level: l)))]),
        group('Work mode', [for (final m in WorkMode.values) Pick(m.label, on: g.modes.contains(m), onTap: () => ws.setGoal(g.copyWith(modes: flip(g.modes, m))))]),
        group('Cities', [for (final c in ws.directory.cities) Pick(c, on: g.cities.contains(c), onTap: () => ws.setGoal(g.copyWith(cities: flip(g.cities, c))))], note: 'Leave empty for anywhere. Remote jobs always count.'),
        group('Skills', [for (final s in ws.directory.skills) Pick(s, on: g.skills.contains(s), onTap: () => ws.setGoal(g.copyWith(skills: flip(g.skills, s))))]),
        SectionTitle('Lowest pay: €${g.minPay}k', top: 22),
        Slider(value: g.minPay.toDouble().clamp(15, 100), min: 15, max: 100, divisions: 17, label: '€${g.minPay}k', onChanged: (v) => ws.setGoal(g.copyWith(minPay: v.round()))),
        weights('What counts in a job', jobReasons),
        weights('What counts in a person', peopleReasons),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => ws.setGoal(g.copyWith(weights: const {})), child: const Text('Set all weights to normal')),
      ]),
    );
  }
}
