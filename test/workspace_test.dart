import 'package:flutter_test/flutter_test.dart';
import 'package:jobflux/domain/analytics.dart';
import 'package:jobflux/domain/models.dart';
import 'package:jobflux/domain/search.dart';
import 'package:jobflux/state/workspace.dart';
import 'support.dart';

void main() {
  test('everything survives a restart', () {
    final store = MemoryStore(), ws = makeSpace(store: store);
    ws.addPerson(name: 'Ada Moss', company: 'Marrow Maps', email: 'ada@fieldnote.example');
    ws.saveSearch(const SavedSearch('Mine', SearchKind.jobs, Query(minPay: 50)));
    final again = Workspace(store, clock: () => tuesday);
    expect(again.toJson().toString(), ws.toJson().toString());
    expect(again.own.single.companyId, 'marrow');
  });

  test('broken storage starts fresh and keeps the old text', () {
    final store = MemoryStore('{"apps":[{"id":1}]}'), ws = Workspace(store, clock: () => tuesday);
    expect((ws.recovered, ws.welcomed, store.broken), (true, false, '{"apps":[{"id":1}]}'));
  });

  test('the example has no entry in the future and clears completely', () {
    final ws = makeSpace();
    expect(ws.history.where((h) => h.at.isAfter(tuesday)), isEmpty);
    final mine = ws.addTask('Keep me');
    ws.clearSample();
    expect(ws.hasSample, isFalse);
    expect((ws.applications.length, ws.sequences.length, ws.mails.length, ws.history.length, ws.lists.length), (0, 0, 0, 0, 0));
    expect(ws.tasks.map((t) => t.id), [mine.id]);
    expect(ws.saved, isEmpty);
  });

  test('a sequence makes one task at a time, on the right day', () {
    final ws = makeSpace(sample: false);
    final s = ws.addSequence('Hi', const [SequenceStep(Channel.network, 0, body: 'x'), SequenceStep(Channel.email, 3, subject: 's', body: 'b')]);
    expect(ws.enrol(s, ['p0', 'p0', 'p1']), 2);
    expect(ws.enrol(s, ['p0']), 0);
    expect(ws.saved, {'p0', 'p1'});
    final first = ws.todayTasks.firstWhere((t) => t.personId == 'p0');
    ws.complete(first);
    final next = ws.openTasks.firstWhere((t) => t.personId == 'p0');
    expect((next.step, next.due), (1, DateTime(2026, 9, 18, 10)));
    final m = ws.saveDraft(personId: 'p0', subject: 's', body: 'b', task: next);
    ws.markSent(m);
    expect(next.done, isTrue);
    expect(s.people.first.state, EnrolState.finished);
    expect(ws.history.where((h) => h.kind == Kind.email).length, 1);
  });

  test('a reply stops the sequence and undo brings it back', () {
    final ws = makeSpace(sample: false);
    final s = ws.addSequence('Hi', const [SequenceStep(Channel.email, 0, subject: 's', body: 'b'), SequenceStep(Channel.call, 2, body: 'c')]);
    ws.enrol(s, ['p0']);
    final m = ws.saveDraft(personId: 'p0', subject: 's', body: 'b', task: ws.todayTasks.single);
    ws.markSent(m);
    expect(ws.openTasks.length, 1);
    ws.markReplied(m);
    expect((ws.openTasks.length, s.people.single.state), (0, EnrolState.replied));
    ws.undo();
    expect((ws.openTasks.length, ws.sequences.single.people.single.state), (1, EnrolState.active));
  });

  test('pausing a sequence hides its tasks', () {
    final ws = makeSpace(), before = ws.todayTasks.length;
    ws.setSequenceActive(ws.sequence('s1')!, false);
    expect(ws.todayTasks.length, lessThan(before));
    ws.setSequenceActive(ws.sequence('s1')!, true);
    expect(ws.todayTasks.length, before);
  });

  test('editing steps keeps people in place', () {
    final ws = makeSpace(sample: false);
    final s = ws.addSequence('Hi', const [SequenceStep(Channel.action, 0, body: 'a'), SequenceStep(Channel.action, 1, body: 'b')]);
    ws.enrol(s, ['p0']);
    ws.complete(ws.todayTasks.single);
    ws.saveSequence(s, 'Hi', const [SequenceStep(Channel.action, 0, body: 'a')]);
    expect((s.people.single.state, ws.openTasks.length), (EnrolState.finished, 0));
  });

  test('the budget counts, stops at zero and renews each month', () {
    var now = tuesday;
    final ws = makeSpace(sample: false, clock: () => now)..setBudget(3);
    final p = ws.person('p0')!, q = ws.person('p1')!;
    expect(ws.reveal(p, phone: true), isTrue);
    expect(ws.reveal(p, phone: true), isTrue);
    expect(ws.left, 1);
    expect(ws.reveal(q, phone: true), isFalse);
    expect(ws.reveal(q), isTrue);
    expect((ws.left, ws.phoneOpen(q), ws.emailOpen(q)), (0, false, true));
    now = DateTime(2026, 10, 1);
    expect(ws.left, 3);
  });

  test('automations run once and never set each other off', () {
    final ws = makeSpace(sample: false);
    final s = ws.addSequence('Hi', const [SequenceStep(Channel.action, 0, body: 'a')]);
    ws.addAutomation(trigger: Trigger.contactSaved, effect: Effect.sequence, target: s.id);
    ws.addAutomation(trigger: Trigger.reachedApplied, effect: Effect.task, target: 'Follow up with {company}', wait: 5);
    ws.toggleSaved(ws.person('p0')!);
    expect(s.people.length, 1);
    final a = ws.track(ws.job('j0')!);
    ws.moveApplication(a, Stage.applied);
    final t = ws.openTasks.last;
    expect((t.title, t.due.day), ('Follow up with Northpier Health', 20));
    expect(ws.automations.map((r) => r.runs), [1, 1]);
  });

  test('moving, closing and opening an application again', () {
    final ws = makeSpace(sample: false), a = ws.track(ws.job('j0')!);
    expect(identical(ws.track(ws.job('j0')!), a), isTrue);
    ws.moveApplication(a, Stage.interview);
    ws.closeApplication(a, 'No answer');
    expect(ws.inStage(Stage.interview), isEmpty);
    ws.moveApplication(a, Stage.interview);
    expect((a.open, a.moves.length), (true, 2));
    ws.moveApplication(a, Stage.applied);
    expect(a.furthest, Stage.interview);
    ws.undo();
    expect(ws.application(a.id)!.stage, Stage.interview);
  });

  test('call back later keeps the task for tomorrow', () {
    final ws = makeSpace(sample: false), p = ws.person('p0')!;
    final t = ws.addTask('Call', channel: Channel.call, personId: p.id);
    ws.logCall(p, outcome: 'Call back later', seconds: 0, task: t, again: true);
    expect((t.done, t.due.day), (false, 16));
    ws.logCall(p, outcome: 'Talked', seconds: 130, note: 'Nice', task: t);
    expect(t.done, isTrue);
    expect(ws.historyOf(personId: p.id).map((h) => h.text), containsAll(['Called Amara Osei: talked, 2 minutes', 'Nice']));
  });

  test('import skips twins and rows without a name', () {
    final ws = makeSpace(sample: false);
    const csv = 'Name,Company,Email\nAda Moss,Fieldnote,ada@f.example\nAda Moss,Fieldnote,ADA@f.example\n,X,y@f.example';
    expect(ws.importCsv(csv), (1, 2));
    expect(ws.importCsv('city\nParis'), (0, 1));
    expect(ws.exportCsv(), contains('Ada Moss,,Fieldnote,,ada@f.example'));
  });

  test('export leaves out details that were never opened', () {
    final ws = makeSpace(sample: false), p = ws.person('p0')!;
    ws.toggleSaved(p);
    expect(ws.exportCsv(), isNot(contains(p.email)));
    ws.reveal(p);
    expect(ws.exportCsv(), contains(p.email));
  });

  test('the report counts what the history holds', () {
    final ws = makeSpace();
    for (final days in [7, 30, 90]) {
      final r = Report(days: days, now: tuesday, history: ws.history, mails: ws.mails, applications: ws.applications, sequences: ws.sequences);
      expect(r.perDay.length, days);
      expect(r.perDay.fold(0, (a, d) => a + d.emails), r.emails);
      expect(r.bars(15).length, lessThanOrEqualTo(15));
      expect(r.bars(15).fold(0, (a, d) => a + d.total), r.perDay.fold(0, (a, d) => a + d.total));
      for (var i = 1; i < r.reached.length; i++) {
        expect(r.reached[i], lessThanOrEqualTo(r.reached[i - 1]));
      }
    }
  });
}
