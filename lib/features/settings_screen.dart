import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/theme_controller.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'contacts_sheets.dart';
import 'shell.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), palette = context.watch<ThemeController>().palette;
    const go = Icon(Icons.chevron_right_rounded);
    return Scaffold(
      appBar: pageBar(context, title: const Text('Settings')),
      body: PageBody(children: [
        const SectionTitle('You', top: 6),
        RowGroup(children: [
          Line(
              title: ws.me.isEmpty ? 'Add your name' : ws.me, sub: 'Signs your emails', end: const Icon(Icons.edit_outlined, size: 19),
              onTap: () async {
                final n = await askText(context, 'Your name', initial: ws.me);
                if (n != null) ws.setMe(n);
              }),
          Line(title: 'Match score', sub: '${ws.goal.level.label} ${ws.goal.dept.label.toLowerCase()}', end: go, onTap: () => context.push('/goal')),
          Line(title: 'Colours', sub: palette.name, end: go, onTap: () => context.push('/colours')),
        ]),
        const SectionTitle('Monthly contact budget'),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${ws.spent} of ${ws.budget} used', style: context.type.titleMedium),
            const SizedBox(height: 10),
            Bar(ws.spent / ws.budget),
            const SizedBox(height: 12),
            Text('An email uses 1, a phone number 2. A limit helps you pick people with care.', style: context.type.bodySmall),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final n in const [20, 50, 100, 200]) Pick('$n', on: ws.budget == n, onTap: () => ws.setBudget(n))]),
          ]),
        ),
        const SectionTitle('Your data'),
        RowGroup(children: [
          Line(title: 'Add a contact', end: go, onTap: () => addContactSheet(context)),
          Line(title: 'Import contacts from CSV', end: go, onTap: () => importSheet(context)),
          Line(title: 'Export saved contacts', sub: 'CSV file', end: go, onTap: () => exportContacts(context)),
          Line(title: 'Export everything', sub: 'JSON file with all your work', end: go, onTap: () => shareText(context, const JsonEncoder.withIndent('  ').convert(ws.toJson()), 'jobflux-workspace.json', 'application/json')),
        ]),
        const SizedBox(height: 12),
        if (ws.hasSample) ...[
          OutlinedButton(
              onPressed: () {
                ws.clearSample();
                say(context, 'Example activity removed', undo: true);
              },
              child: const Text('Remove the example activity')),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: context.jf.bad),
            onPressed: () async {
              if (await confirm(context, 'Erase everything?', 'Your contacts, pipeline, sequences and notes will be deleted from this device. This cannot be undone.', 'Erase')) ws.eraseAll();
            },
            child: const Text('Erase everything')),
        const SectionTitle('About'),
        Text('The people, companies and jobs in the directory are invented samples. Contacts and applications you add are kept on this device only. JOBFLUX has no account and sends nothing by itself.', style: context.type.bodyMedium),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerLeft, child: TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero), onPressed: () => showLicensePage(context: context, applicationName: 'JOBFLUX', applicationVersion: '1.0.0'), child: const Text('Open source licences'))),
      ]),
    );
  }
}
