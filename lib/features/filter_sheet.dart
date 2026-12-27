import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/search.dart';
import '../state/search_state.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';

Set<T> _flip<T>(Set<T> s, T v) => s.contains(v) ? ({...s}..remove(v)) : {...s, v};

/// One removable chip for each filter in use.
List<Widget> filterChips(Query q, ValueChanged<Query> set) => [
      for (final v in q.depts) _chip(v.label, () => set(q.copyWith(depts: _flip(q.depts, v)))),
      for (final v in q.ranks) _chip(v.label, () => set(q.copyWith(ranks: _flip(q.ranks, v)))),
      for (final v in q.levels) _chip(v.label, () => set(q.copyWith(levels: _flip(q.levels, v)))),
      for (final v in q.modes) _chip(v.label, () => set(q.copyWith(modes: _flip(q.modes, v)))),
      for (final v in q.cities) _chip(v, () => set(q.copyWith(cities: _flip(q.cities, v)))),
      for (final v in q.industries) _chip(v, () => set(q.copyWith(industries: _flip(q.industries, v)))),
      for (final v in q.sizes) _chip('${Query.sizeLabel(v)} people', () => set(q.copyWith(sizes: _flip(q.sizes, v)))),
      if (q.minScore > 0) _chip('Match ${q.minScore}+', () => set(q.copyWith(minScore: 0))),
      if (q.minPay > 0) _chip('From €${q.minPay}k', () => set(q.copyWith(minPay: 0))),
      if (q.hiring) _chip('Hiring now', () => set(q.copyWith(hiring: false))),
      if (q.savedOnly) _chip('Saved', () => set(q.copyWith(savedOnly: false))),
    ];
Widget _chip(String label, VoidCallback off) => Pick(label, on: true, onTap: off, onRemove: off);

Future<void> openFilters(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (_) => DraggableScrollableSheet(expand: false, initialChildSize: .85, maxChildSize: .95, minChildSize: .4, builder: (_, scroll) => _Filters(scroll)),
    );

class _Filters extends StatelessWidget {
  const _Filters(this.scroll);
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SearchState>(), ws = context.watch<Workspace>(), q = st.query, k = st.kind;
    final n = switch (k) { SearchKind.people => ws.findPeople(q).length, SearchKind.companies => ws.findCompanies(q).length, SearchKind.jobs => ws.findJobs(q).length };
    Widget group<T>(String title, Iterable<T> all, Set<T> on, String Function(T) label, void Function(Set<T>) set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 20, bottom: 10), child: Text(title, style: context.type.titleMedium)),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final v in all) Pick(label(v), on: on.contains(v), onTap: () => set(_flip(on, v)))]),
        ]);
    Widget toggle(String title, bool on, ValueChanged<bool> set) =>
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(title, style: context.type.titleMedium), value: on, onChanged: set);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
        child: Row(children: [
          Expanded(child: Text('Filter ${k.label.toLowerCase()}', style: context.type.headlineSmall)),
          TextButton(onPressed: q.active == 0 ? null : () => st.set(Query(text: q.text, sort: q.sort)), child: const Text('Clear')),
        ]),
      ),
      Expanded(
        child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          group('Match score', const [40, 60, 80], {q.minScore}, (v) => v == 80 ? 'Excellent, 80+' : v == 60 ? 'Good, 60+' : 'Fair, 40+', (s) => st.set(q.copyWith(minScore: s.length < 2 ? 0 : s.last))),
          group('Field', Dept.values, q.depts, (v) => v.label, (s) => st.set(q.copyWith(depts: s))),
          if (k == SearchKind.people) group('Seniority', Rank.values, q.ranks, (v) => v.label, (s) => st.set(q.copyWith(ranks: s))),
          if (k == SearchKind.jobs) ...[
            group('Level', JobLevel.values, q.levels, (v) => v.label, (s) => st.set(q.copyWith(levels: s))),
            group('Work mode', WorkMode.values, q.modes, (v) => v.label, (s) => st.set(q.copyWith(modes: s))),
            Padding(padding: const EdgeInsets.only(top: 20), child: Text(q.minPay == 0 ? 'Pay: any' : 'Pay: can reach €${q.minPay}k', style: context.type.titleMedium)),
            Slider(value: q.minPay.toDouble(), max: 90, divisions: 18, label: '€${q.minPay}k', onChanged: (v) => st.set(q.copyWith(minPay: v.round()))),
          ],
          group('City', ws.directory.cities, q.cities, (v) => v, (s) => st.set(q.copyWith(cities: s))),
          group('Industry', ws.directory.industries, q.industries, (v) => v, (s) => st.set(q.copyWith(industries: s))),
          group('Company size', const [0, 1, 2, 3], q.sizes, Query.sizeLabel, (s) => st.set(q.copyWith(sizes: s))),
          const SizedBox(height: 12),
          if (k != SearchKind.jobs) toggle(k == SearchKind.people ? 'Company is hiring in my field' : 'Has open jobs', q.hiring, (v) => st.set(q.copyWith(hiring: v))),
          toggle(k == SearchKind.jobs ? 'Already in my pipeline' : 'Saved only', q.savedOnly, (v) => st.set(q.copyWith(savedOnly: v))),
        ]),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: Text('Show $n'))),
        ),
      ),
    ]);
  }
}
