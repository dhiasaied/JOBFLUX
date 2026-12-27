import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/search.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'contacts_sheets.dart';
import 'search_screen.dart';
import 'shell.dart';
import 'tiles.dart';

class ListsScreen extends StatelessWidget {
  const ListsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>();
    return Scaffold(
      appBar: pageBar(context, title: const Text('Lists'), actions: [IconButton(tooltip: 'New list', onPressed: () => _new(context, ws), icon: const Icon(Icons.add_rounded, size: 27)), const SizedBox(width: 6)]),
      body: PageBody(children: [
        if (ws.lists.isEmpty) Empty('Group what belongs together', 'Make a list of people, companies or jobs, then act on all of them at once.', icon: Icons.format_list_bulleted_rounded, action: 'New list', onAction: () => _new(context, ws)),
        for (final k in SearchKind.values)
          if (ws.lists.any((l) => l.kind == k)) ...[
            SectionTitle(k.label, top: k == SearchKind.people ? 8 : 26),
            RowGroup(children: [for (final l in ws.lists.where((l) => l.kind == k)) Line(title: l.name, sub: count(l.ids.length, 'item'), end: const Icon(Icons.chevron_right_rounded), onTap: () => context.push('/list/${l.id}'))]),
          ],
      ]),
    );
  }

  Future<void> _new(BuildContext context, Workspace ws) async {
    final k = await openSheet<SearchKind>(context, 'A list of what?', (sheet) => RowGroup(children: [for (final k in SearchKind.values) Line(title: k.label, onTap: () => Navigator.pop(sheet, k))]));
    if (k == null || !context.mounted) return;
    final name = await askText(context, 'Name the list', hint: 'Teams I would join tomorrow', action: 'Create list');
    if (name == null || !context.mounted) return;
    context.push('/list/${ws.addList(name, k).id}');
  }
}

class ListScreen extends StatelessWidget {
  const ListScreen(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), l = ws.list(id);
    if (l == null) return const LostScreen(what: 'This list');
    Widget row(String key, Widget tile) => Dismissible(
          key: ValueKey(key),
          direction: DismissDirection.endToStart,
          background: Container(color: context.jf.badTint, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: Icon(Icons.remove_circle_outline_rounded, color: context.jf.bad)),
          confirmDismiss: (_) async {
            ws.toggleInList(l, [key], false);
            return false;
          },
          child: tile,
        );
    final rows = [
      for (final i in l.ids)
        switch (l.kind) {
          SearchKind.people => ws.person(i) == null ? null : row(i, PersonTile(ws.person(i)!)),
          SearchKind.companies => ws.company(i) == null ? null : row(i, CompanyTile(ws.company(i)!)),
          SearchKind.jobs => ws.job(i) == null ? null : row(i, JobTile(ws.job(i)!)),
        },
    ].nonNulls.toList();
    return Scaffold(
      appBar: pageBar(context, actions: [
        PopupMenuButton<String>(
          tooltip: 'More',
          onSelected: (v) async {
            switch (v) {
              case 'name':
                final n = await askText(context, 'Rename list', initial: l.name);
                if (n != null) ws.renameList(l, n);
              case 'csv': await exportContacts(context, l.ids);
              default:
                context.pop();
                ws.removeList(l);
                say(context, '${l.name} deleted', undo: true);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'name', child: Text('Rename')),
            if (l.kind == SearchKind.people && l.ids.isNotEmpty) const PopupMenuItem(value: 'csv', child: Text('Export as CSV')),
            const PopupMenuItem(value: 'delete', child: Text('Delete list')),
          ],
        ),
        const SizedBox(width: 6),
      ]),
      body: PageBody(children: [
        Semantics(header: true, child: Text(l.name, style: context.type.headlineMedium)),
        const SizedBox(height: 4),
        Text(count(rows.length, 'item'), style: context.type.bodySmall),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          Empty('This list is empty', 'In Search, tap the picture of anything you want to keep, then choose List.', action: 'Go to Search', onAction: () => showResults(context, l.kind, const Query()))
        else ...[
          if (l.kind == SearchKind.people) ...[
            OutlinedButton.icon(onPressed: () => chooseSequence(context, [...l.ids]), icon: const Icon(Icons.send_outlined, size: 18), label: const Text('Add everyone to a sequence')),
            const SizedBox(height: 12),
          ],
          RowGroup(children: rows),
          const SizedBox(height: 12),
          Text('Swipe left to take something out.', style: context.type.bodySmall),
        ],
      ]),
    );
  }
}
