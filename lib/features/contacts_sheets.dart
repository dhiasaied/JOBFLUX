import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/format.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';

void addContactSheet(BuildContext context) => openSheet<void>(context, 'Add a contact', (_) => _ContactForm((p) => context.push('/person/${p.id}')));

class _ContactForm extends StatefulWidget {
  const _ContactForm(this.onAdded);
  final ValueChanged<Person> onAdded;
  @override
  State<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<_ContactForm> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in ['Name', 'Job title', 'Company', 'City', 'Email', 'Phone']) k: TextEditingController()};
  var _dept = Dept.talent;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final e in _c.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                controller: e.value,
                decoration: InputDecoration(labelText: e.key),
                textInputAction: TextInputAction.next,
                textCapitalization: e.key == 'Email' ? TextCapitalization.none : TextCapitalization.words,
                keyboardType: e.key == 'Email' ? TextInputType.emailAddress : e.key == 'Phone' ? TextInputType.phone : null,
                validator: (v) => switch (e.key) {
                  'Name' when v!.trim().isEmpty => 'Write a name',
                  'Email' when v!.trim().isNotEmpty && !validEmail(v) => 'This address looks incomplete',
                  _ => null,
                },
              ),
            ),
          DropdownButtonFormField<Dept>(
            value: _dept,
            decoration: const InputDecoration(labelText: 'Works in'),
            items: [for (final d in Dept.values) DropdownMenuItem(value: d, child: Text(d.label))],
            onChanged: (v) => _dept = v!,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              String t(String k) => _c[k]!.text;
              final p = context.read<Workspace>().addPerson(name: t('Name'), title: t('Job title'), company: t('Company'), city: t('City'), email: t('Email'), phone: t('Phone'), dept: _dept);
              Navigator.pop(context);
              widget.onAdded(p);
            },
            child: const Text('Add contact'),
          ),
        ]),
      );
}

bool validEmail(String v) => RegExp(r'^[^@\s,;?&]+@[^@\s,;?&]+\.[^@\s,;?&]{2,}$').hasMatch(v.trim());

Future<void> importSheet(BuildContext context) async {
  final text = await askText(context, 'Import from CSV', lines: 6, action: 'Import contacts', hint: 'name,title,company,city,email,phone\nAda Moss,Recruiter,Fieldnote,Leeds,ada@fieldnote.example,');
  if (text == null || !context.mounted) return;
  final (added, skipped) = context.read<Workspace>().importCsv(text);
  say(
    context,
    added == 0 && skipped == 0
        ? 'Nothing to import. The first row must name the columns.'
        : added == 0
            ? 'No contact added. Check for a "name" column, or contacts you already have.'
            : '${count(added, 'contact')} added${skipped > 0 ? ', $skipped skipped' : ''}',
    undo: added > 0,
  );
}

Future<void> exportContacts(BuildContext context, [Iterable<String>? ids]) async {
  final ws = context.read<Workspace>();
  if ((ids ?? ws.saved).isEmpty) return say(context, 'Save a contact first, then export');
  await shareText(context, ws.exportCsv(ids), 'jobflux-contacts.csv', 'text/csv');
}

/// Hands a text file to the share sheet, or copies it where sharing fails.
Future<void> shareText(BuildContext context, String text, String name, String type) async {
  final box = context.findRenderObject() as RenderBox?;
  try {
    await Share.shareXFiles([XFile.fromData(utf8.encode(text), mimeType: type, name: name)],
        fileNameOverrides: [name], sharePositionOrigin: box == null || !box.hasSize ? null : box.localToGlobal(Offset.zero) & box.size);
  } catch (_) {
    if (context.mounted) await copyText(context, text, 'Sharing is not available here, so the content was');
  }
}
