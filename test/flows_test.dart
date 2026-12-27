import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobflux/core/palette.dart';
import 'package:jobflux/core/theme.dart';
import 'package:jobflux/domain/models.dart';
import 'package:jobflux/state/theme_controller.dart';
import 'package:jobflux/widgets/colour_wheel.dart';
import 'package:jobflux/widgets/common.dart';
import 'package:provider/provider.dart';
import 'support.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('first visit leads to a working home page', (t) async {
    await openApp(t, '/', welcomed: false);
    await tapOn(t, find.text('Get started'));
    await t.enterText(find.byType(TextField), 'Dhia Saied');
    await tapOn(t, find.text('Senior'));
    await tapOn(t, find.text('Continue'));
    await tapOn(t, find.text('Open JOBFLUX'));
    expect(find.text('Good morning, Dhia'), findsOneWidget);
    expect(space(t).goal.level, JobLevel.senior);
  });

  testWidgets('filter, pick and add jobs to the pipeline', (t) async {
    final ws = await openApp(t, '/search', sample: false);
    await tapOn(t, find.byTooltip('Filters'));
    await tapOn(t, find.widgetWithText(Pick, 'Remote'));
    await tapOn(t, find.textContaining('Show '));
    final n = ws.directory.jobs.where((j) => j.mode == WorkMode.remote).length;
    expect(find.text('$n jobs'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Select Mobile Engineer'));
    await t.pumpAndSettle();
    await tapOn(t, find.text('Pipeline').first);
    expect(ws.applications.single.role, 'Mobile Engineer');
  });

  testWidgets('show an email, then add the person to a sequence', (t) async {
    final ws = await openApp(t, '/person/p7');
    expect(find.textContaining('hanne.vogel'), findsNothing);
    await tapOn(t, find.text('Show').first);
    expect(find.text('hanne.vogel@tidelock.example'), findsOneWidget);
    await tapOn(t, find.text('Add to sequence'));
    await tapOn(t, find.text('First hello'));
    expect(ws.sequence('s1')!.people.last.personId, 'p7');
  });

  testWidgets('drag a card to the next stage and undo', (t) async {
    final ws = await openApp(t, '/pipeline');
    final from = t.getCenter(find.text('Creative Developer'));
    final g = await t.startGesture(from);
    await t.pump(const Duration(milliseconds: 400));
    await g.moveTo(from + const Offset(60, 10));
    await t.pump();
    await g.moveTo(Offset(330, from.dy));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(ws.application('a9')!.stage, Stage.applied);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(ws.application('a9')!.stage, Stage.saved);
  });

  testWidgets('work through the queue', (t) async {
    final ws = await openApp(t, '/queue');
    final n = ws.todayTasks.length;
    expect(find.text('1 of $n'), findsOneWidget);
    await tapOn(t, find.text('Mark as done'));
    expect(ws.todayTasks.length, n - 1);
    expect(find.text('2 of $n'), findsOneWidget);
    for (var i = 1; i < n; i++) {
      await tapOn(t, find.text('Skip for now'));
    }
    expect(find.text('1 task done'), findsOneWidget);
  });

  testWidgets('swipe a task away and back', (t) async {
    final ws = await openApp(t, '/tasks');
    final n = ws.todayTasks.length;
    await t.drag(find.text('Compare the Marrow Maps offer with my list'), const Offset(330, 0));
    await t.pumpAndSettle();
    expect(ws.todayTasks.length, n - 1);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(ws.todayTasks.length, n);
  });

  testWidgets('an email with gaps cannot leave', (t) async {
    await openApp(t, '/write?person=p9');
    FilledButton send() => t.widget(find.ancestor(of: find.text('Open in my mail app'), matching: find.byWidgetPredicate((w) => w is FilledButton)));
    expect(find.textContaining('Only you can fill in'), findsOneWidget);
    expect(send().onPressed, isNull);
    await tapOn(t, find.text('Short'));
    expect(send().onPressed, isNotNull);
  });

  testWidgets('without a mail app the email can be marked by hand', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/url_launcher'), (_) async => false);
    final ws = await openApp(t, '/write?person=p9');
    final sent = ws.mails.where((m) => m.sent).length;
    await tapOn(t, find.text('Short'));
    await tapOn(t, find.text('Open in my mail app'));
    expect(find.text('No mail app opened'), findsOneWidget);
    await tapOn(t, find.text('Yes, mark as sent'));
    expect(ws.mails.where((m) => m.sent).length, sent + 1);
  });

  testWidgets('the wheel recolours the whole app and is remembered', (t) async {
    await openApp(t, '/colours');
    final theme = t.element(find.byType(Scaffold).first).read<ThemeController>();
    final box = t.getRect(find.byType(ColourWheel));
    await t.dragFrom(box.topCenter + const Offset(0, 14), const Offset(60, 20));
    await t.pumpAndSettle();
    expect(theme.palette.flare, isNot(Palette.ember.flare));
    expect(theme.palette.ink, Palette.ember.ink);
    await t.enterText(find.byType(TextField), '2FA37B');
    await t.pumpAndSettle();
    go(t, '/');
    await t.pumpAndSettle();
    expect(hexOf(t.element(find.byType(Scaffold).first).jf.flare), '2FA37B');
  });

  testWidgets('the assistant answers and adds a reminder', (t) async {
    final ws = await openApp(t, '/ask');
    await tapOn(t, find.text('Recruiters in Berlin'));
    expect(find.text('Lea Brandt'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Remind me to update my CV tomorrow');
    await tapOn(t, find.byTooltip('Ask'));
    expect(ws.tasks.last.title, 'Update my CV');
  });

  testWidgets('add an application found elsewhere', (t) async {
    final ws = await openApp(t, '/pipeline', sample: false);
    await tapOn(t, find.byTooltip('Add an application'));
    await t.enterText(find.widgetWithText(TextField, 'Role'), 'App Developer');
    await t.enterText(find.widgetWithText(TextField, 'Company'), 'Fieldnote');
    await t.pumpAndSettle();
    await tapOn(t, find.text('Add to pipeline'));
    expect(ws.applications.single.company, 'Fieldnote');
  });

  testWidgets('a link to something deleted explains itself', (t) async {
    await openApp(t, '/person/nobody');
    expect(find.text('This contact is not here'), findsOneWidget);
  });
}
