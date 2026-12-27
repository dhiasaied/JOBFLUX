import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/search.dart';
import '../state/search_state.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'contacts_sheets.dart';
import 'filter_sheet.dart';
import 'shell.dart';
import 'tiles.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _text = TextEditingController(text: context.read<SearchState>().query.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), st = context.watch<SearchState>(), q = st.query;
    if (_text.text != q.text) _text.text = q.text;
    final (List<Widget> rows, List<String> ids) = switch (st.kind) {
      SearchKind.people => () {
          final r = ws.findPeople(q);
          return (<Widget>[for (final p in r) PersonTile(p, picked: st.picked.contains(p.id), onPick: () => st.pick(p.id))], [for (final p in r) p.id]);
        }(),
      SearchKind.companies => () {
          final r = ws.findCompanies(q);
          return (<Widget>[for (final c in r) CompanyTile(c, picked: st.picked.contains(c.id), onPick: () => st.pick(c.id))], [for (final c in r) c.id]);
        }(),
      SearchKind.jobs => () {
          final r = ws.findJobs(q);
          return (<Widget>[for (final j in r) JobTile(j, picked: st.picked.contains(j.id), onPick: () => st.pick(j.id))], [for (final j in r) j.id]);
        }(),
    };
    final searches = ws.searches.where((s) => s.kind == st.kind).toList();
    final chips = filterChips(q, st.set);

    return Scaffold(
      appBar: tabBar(context, 'Search', actions: [
        PopupMenuButton<String>(
          tooltip: 'Contacts',
          icon: const Icon(Icons.person_add_alt_1_outlined),
          onSelected: (v) => switch (v) { 'add' => addContactSheet(context), 'import' => importSheet(context), _ => exportContacts(context) },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'add', child: Text('Add a contact')),
            PopupMenuItem(value: 'import', child: Text('Import from CSV')),
            PopupMenuItem(value: 'export', child: Text('Export saved contacts')),
          ],
        ),
      ]),
      bottomNavigationBar: st.picked.isEmpty ? null : _BulkBar(st),
      body: LayoutBuilder(builder: (context, box) {
        final side = PageBody.side(context, box.maxWidth, 1040);
        final two = box.maxWidth - side * 2 >= 820;
        return CustomScrollView(slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 2, side, 0),
            sliver: SliverList.list(children: [
              Segments(items: {for (final k in SearchKind.values) k: k.label}, value: st.kind, onChanged: (k) => st.show(k)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    onChanged: (v) => st.set(q.copyWith(text: v)),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      hintText: switch (st.kind) { SearchKind.people => 'Name, title or company', SearchKind.companies => 'Company, field or tool', SearchKind.jobs => 'Title, skill or city' },
                      suffixIcon: q.text.isEmpty ? null : IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => st.set(q.copyWith(text: ''))),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: q.active > 0, label: Text('${q.active}'), backgroundColor: context.jf.flare, textColor: context.jf.onFlare,
                  child: IconButton.outlined(
                    tooltip: 'Filters',
                    style: IconButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)), side: BorderSide(color: context.jf.line), backgroundColor: context.jf.surface),
                    onPressed: () => openFilters(context),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ]),
              if (searches.isNotEmpty || chips.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ...chips,
                  if (chips.isEmpty)
                    for (final s in searches) Pick(s.name, icon: Icons.history_rounded, on: false, onTap: () => st.show(s.kind, s.query), onRemove: () => ws.removeSearch(s)),
                  if (chips.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(minimumSize: const Size(40, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
                      onPressed: () async {
                        final name = await askText(context, 'Save this search', hint: 'Remote Flutter jobs', action: 'Save search');
                        if (name == null) return;
                        ws.saveSearch(SavedSearch(name, st.kind, q));
                        if (context.mounted) say(context, 'Search saved');
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18), label: const Text('Save search'),
                    ),
                ]),
              ],
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Semantics(liveRegion: true, child: Text('${rows.length} ${switch (st.kind) { SearchKind.people => rows.length == 1 ? 'person' : 'people', SearchKind.companies => rows.length == 1 ? 'company' : 'companies', SearchKind.jobs => rows.length == 1 ? 'job' : 'jobs' }}', style: context.type.labelMedium))),
                PopupMenuButton<SortBy>(
                  tooltip: 'Sort',
                  initialValue: q.sort,
                  onSelected: (s) => st.set(q.copyWith(sort: s)),
                  itemBuilder: (_) => [for (final s in SortBy.values) if (s != SortBy.newest || st.kind == SearchKind.jobs) PopupMenuItem(value: s, child: Text(s.label))],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [Text(q.sort.label, style: context.type.labelMedium), const Icon(Icons.expand_more_rounded, size: 20)]),
                  ),
                ),
              ]),
            ]),
          ),
          if (rows.isEmpty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: SliverToBoxAdapter(
                child: Empty('No match', 'Take away a filter or use fewer words.', icon: Icons.search_off_rounded, action: 'Clear everything', onAction: () => st.set(const Query())),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, 28),
              sliver: DecoratedSliver(
                decoration: BoxDecoration(color: context.jf.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: context.jf.line)),
                sliver: SliverList.separated(
                  itemCount: two ? (rows.length + 1) ~/ 2 : rows.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, i) => Material(
                    type: MaterialType.transparency,
                    child: two
                        ? IntrinsicHeight(
                            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Expanded(child: rows[i * 2]),
                              const VerticalDivider(width: 1),
                              Expanded(child: i * 2 + 1 < rows.length ? rows[i * 2 + 1] : const SizedBox()),
                            ]),
                          )
                        : rows[i],
                  ),
                ),
              ),
            ),
          if (st.picked.isNotEmpty && ids.isNotEmpty) const SliverToBoxAdapter(child: SizedBox(height: 8)),
        ]);
      }),
    );
  }
}

class _BulkBar extends StatelessWidget {
  const _BulkBar(this.st);
  final SearchState st;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, ws = context.read<Workspace>(), ids = st.picked.toList();
    Widget act(IconData icon, String label, VoidCallback go) => TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: c.onPanel, padding: const EdgeInsets.symmetric(horizontal: 10)), onPressed: go, icon: Icon(icon, size: 19), label: Text(label));
    return Material(
      color: c.panel,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(children: [
            IconButton(tooltip: 'Clear selection', onPressed: st.clearPicked, icon: Icon(Icons.close_rounded, color: c.onPanel)),
            Text('${ids.length}', style: context.type.titleLarge!.copyWith(color: c.onPanel), semanticsLabel: '${ids.length} selected'),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal, reverse: true,
                child: Row(children: [
                  act(Icons.playlist_add_rounded, 'List', () async {
                    await chooseLists(context, st.kind, ids);
                    st.clearPicked();
                  }),
                  if (st.kind == SearchKind.people)
                    act(Icons.send_outlined, 'Sequence', () async {
                      await chooseSequence(context, ids);
                      st.clearPicked();
                    }),
                  if (st.kind == SearchKind.jobs)
                    act(Icons.moving_rounded, 'Pipeline', () {
                      for (final id in ids) {
                        ws.track(ws.job(id)!);
                      }
                      st.clearPicked();
                      say(context, '${count(ids.length, 'job')} in your pipeline');
                    }),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Opens the search page with [q] applied.
void showResults(BuildContext context, SearchKind kind, Query q) {
  context.read<SearchState>().show(kind, q);
  context.go('/search');
}
