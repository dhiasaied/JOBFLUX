import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/format.dart';
import '../data/directory.dart';
import '../data/sample_workspace.dart';
import '../data/workspace_store.dart';
import '../domain/csv.dart';
import '../domain/models.dart';
import '../domain/scoring.dart';
import '../domain/search.dart';
import '../domain/writer.dart';

/// Everything the person has done, and the rules for changing it.
/// Widgets read lists from here and never change them directly.
class Workspace extends ChangeNotifier {
  Workspace(this._store, {DateTime Function()? clock, Directory? directory})
      : now = clock ?? DateTime.now,
        directory = directory ?? Directory.sample {
    final raw = _store.read();
    if (raw != null) {
      try {
        _load(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        // Keep the unreadable copy so nothing is lost without a trace.
        _store.keepBroken(raw);
        _reset();
        recovered = true;
      }
    }
  }

  final WorkspaceStore _store;
  final DateTime Function() now;
  final Directory directory;

  /// True when the stored data could not be read and a new workspace began.
  bool recovered = false;

  bool welcomed = false;
  String me = '';
  Goal goal = const Goal();
  int budget = 50;
  List<Person> own = [];
  List<Application> applications = [];
  List<Sequence> sequences = [];
  List<Task> tasks = [];
  List<Mail> mails = [];
  List<Activity> history = [];
  List<Interview> interviews = [];
  List<SavedList> lists = [];
  List<Automation> automations = [];
  List<SavedSearch> searches = [];
  Set<String> saved = {}, savedCompanies = {}, _email = {}, _phone = {};
  String _month = '';
  int _spent = 0;
  int _next = 1;

  // ---- reading -------------------------------------------------------------

  late final _companyById = {for (final c in directory.companies) c.id: c};
  late final _jobById = {for (final j in directory.jobs) j.id: j};
  late final _personById = {for (final p in directory.people) p.id: p};

  Iterable<Person> get people => own.followedBy(directory.people);
  Person? person(String? id) => id == null ? null : _personById[id] ?? own.where((p) => p.id == id).firstOrNull;
  Company? company(String? id) => _companyById[id];
  Job? job(String? id) => _jobById[id];

  /// Own contacts may carry a typed company name instead of an id.
  String companyName(Person p) => _companyById[p.companyId]?.name ?? p.companyId;
  List<Job> jobsAt(String companyId) => [for (final j in directory.jobs) if (j.companyId == companyId) j];
  List<Person> peopleAt(String companyId) => [for (final p in people) if (p.companyId == companyId) p];
  Application? application(String? id) => applications.where((a) => a.id == id).firstOrNull;
  Application? applicationFor(String jobId) => applications.where((a) => a.jobId == jobId).firstOrNull;
  Sequence? sequence(String? id) => sequences.where((s) => s.id == id).firstOrNull;
  SavedList? list(String? id) => lists.where((l) => l.id == id).firstOrNull;

  bool emailOpen(Person p) => p.mine || _email.contains(p.id);
  bool phoneOpen(Person p) => p.mine || _phone.contains(p.id);

  final _scores = <String, Score>{};
  Score personScore(Person p) => _scores[p.id] ??= scorePerson(p, goal, jobsAt(p.companyId));
  Score jobScore(Job j) => _scores[j.id] ??= scoreJob(j, goal);
  Score companyScore(Company c) => _scores[c.id] ??= scoreCompany(c, goal, jobsAt(c.id));

  bool _live(Task t) {
    if (t.sequenceId == null) return true;
    final s = sequence(t.sequenceId);
    if (s == null || !s.active) return false;
    return s.people.any((e) => e.personId == t.personId && e.state == EnrolState.active);
  }

  /// Open tasks that are not held back by a paused sequence, soonest first.
  List<Task> get openTasks => tasks.where((t) => !t.done && _live(t)).toList()
    ..sort((a, b) {
      final d = dayOf(a.due).compareTo(dayOf(b.due));
      if (d != 0) return d;
      if (a.high != b.high) return a.high ? -1 : 1;
      return a.due.compareTo(b.due);
    });
  List<Task> get todayTasks => openTasks.where((t) => daysBetween(now(), t.due) <= 0).toList();
  List<Interview> get upcoming => interviews.where((i) => i.at.add(Duration(minutes: i.minutes)).isAfter(now())).toList()..sort((a, b) => a.at.compareTo(b.at));
  List<Application> inStage(Stage s) => applications.where((a) => a.open && a.stage == s).toList()..sort((a, b) => b.since.compareTo(a.since));
  List<Activity> historyOf({String? personId, String? appId}) =>
      history.where((h) => (personId != null && h.personId == personId) || (appId != null && h.appId == appId)).toList()
        ..sort((a, b) => b.at.compareTo(a.at));
  bool get hasSample => applications.any((a) => a.sample) || sequences.any((s) => s.sample) || tasks.any((t) => t.sample);

  int get spent => _month == _monthKey ? _spent : 0;
  int get left => (budget - spent).clamp(0, budget);
  String get _monthKey => '${now().year}-${now().month}';

  List<Person> findPeople(Query q) {
    final r = people.where((p) => q.person(p, company(p.companyId), score: personScore(p).value, saved: saved.contains(p.id), isHiring: jobsAt(p.companyId).any((j) => j.dept == goal.dept))).toList();
    return r..sort((a, b) => q.sort == SortBy.name ? a.name.compareTo(b.name) : _by(personScore(b).value, personScore(a).value, a.name, b.name));
  }

  List<Company> findCompanies(Query q) {
    final r = directory.companies.where((c) => q.company(c, score: companyScore(c).value, saved: savedCompanies.contains(c.id), jobs: jobsAt(c.id))).toList();
    return r..sort((a, b) => q.sort == SortBy.name ? a.name.compareTo(b.name) : _by(companyScore(b).value, companyScore(a).value, a.name, b.name));
  }

  List<Job> findJobs(Query q) {
    final r = directory.jobs.where((j) => q.job(j, company(j.companyId)!, score: jobScore(j).value, saved: applicationFor(j.id) != null)).toList();
    return r..sort((a, b) => switch (q.sort) {
          SortBy.name => a.title.compareTo(b.title),
          SortBy.newest => _by(a.age, b.age, a.title, b.title),
          SortBy.score => _by(jobScore(b).value, jobScore(a).value, a.title, b.title),
        });
  }

  static int _by(int a, int b, String x, String y) => a != b ? a.compareTo(b) : x.compareTo(y);

  String fillFor(String text, Person p, {String? role}) =>
      fill(text, person: p, company: companyName(p), me: me, goal: goal, role: role ?? jobsAt(p.companyId).where((j) => j.dept == goal.dept).firstOrNull?.title);

  // ---- changing ------------------------------------------------------------

  String? _undo;

  /// Restores the state from before the last change that offered an undo.
  void undo() {
    final u = _undo;
    if (u == null) return;
    _undo = null;
    _load(jsonDecode(u) as Map<String, dynamic>);
    _commit();
  }

  void _mark() => _undo = jsonEncode(toJson());
  String _id(String p) => '$p-${_next++}';
  void _log(Kind k, String text, {String? personId, String? appId}) => history.add(Activity(k, now(), text, personId: personId, appId: appId));
  void _commit() {
    unawaited(_store.write(jsonEncode(toJson())));
    notifyListeners();
  }

  void welcome({required String name, required Goal goal, required bool sample}) {
    me = name.trim();
    this.goal = goal;
    _scores.clear();
    if (sample) _addSample();
    welcomed = true;
    _commit();
  }

  void _addSample() {
    final s = Sample(now(), directory);
    applications.addAll(s.applications);
    sequences.addAll(s.sequences);
    tasks.addAll(s.tasks);
    mails.addAll(s.mails);
    history.addAll(s.history);
    interviews.addAll(s.interviews);
    lists.addAll(s.lists);
    automations.addAll(s.automations);
    saved.addAll(s.saved);
    savedCompanies.addAll(s.companies);
    _email.addAll(s.email);
    _phone.addAll(s.phone);
  }

  /// Takes out the example activity and keeps what the person made.
  void clearSample() {
    _mark();
    final keepPeople = {for (final s in sequences) if (!s.sample) ...s.people.map((e) => e.personId), for (final t in tasks) if (!t.sample && t.personId != null) t.personId!};
    final s = Sample(now(), directory);
    applications.removeWhere((a) => a.sample);
    sequences.removeWhere((a) => a.sample);
    tasks.removeWhere((a) => a.sample || (a.sequenceId != null && sequence(a.sequenceId) == null));
    mails.removeWhere((a) => a.sample);
    history.removeWhere((a) => a.sample);
    interviews.removeWhere((a) => a.sample);
    lists.removeWhere((a) => a.sample);
    automations.removeWhere((a) => a.sample || (a.effect == Effect.list && list(a.target) == null) || (a.effect == Effect.sequence && sequence(a.target) == null));
    saved.removeWhere((id) => s.saved.contains(id) && !keepPeople.contains(id));
    savedCompanies.removeAll(s.companies);
    _commit();
  }

  void eraseAll() {
    _reset();
    _commit();
  }

  void setMe(String v) {
    me = v.trim();
    _commit();
  }

  void setGoal(Goal g) {
    goal = g;
    _scores.clear();
    _commit();
  }

  void setBudget(int v) {
    budget = v;
    _commit();
  }

  /// Opens a contact detail and spends from the monthly budget:
  /// one for an email, two for a phone number.
  bool reveal(Person p, {bool phone = false}) {
    final set = phone ? _phone : _email;
    if (p.mine || set.contains(p.id)) return true;
    final cost = phone ? 2 : 1;
    if (left < cost) return false;
    if (_month != _monthKey) {
      _month = _monthKey;
      _spent = 0;
    }
    _spent += cost;
    set.add(p.id);
    _savePerson(p);
    _commit();
    return true;
  }

  void _savePerson(Person p) {
    if (!saved.add(p.id)) return;
    _log(Kind.saved, 'Saved ${p.name}', personId: p.id);
    _fire(Trigger.contactSaved, person: p);
  }

  void toggleSaved(Person p) {
    _mark();
    if (saved.contains(p.id)) {
      saved.remove(p.id);
    } else {
      _savePerson(p);
    }
    _commit();
  }

  void toggleCompany(Company c) {
    savedCompanies.contains(c.id) ? savedCompanies.remove(c.id) : savedCompanies.add(c.id);
    _commit();
  }

  Person addPerson({required String name, String title = '', String company = '', String city = '', String email = '', String phone = '', Dept dept = Dept.talent, Rank rank = Rank.member}) {
    final p = _makePerson(name, title, company, city, email, phone, dept, rank);
    _commit();
    return p;
  }

  Person _makePerson(String name, String title, String company, String city, String email, String phone, Dept dept, Rank rank) {
    final known = directory.companies.where((c) => c.name.toLowerCase() == company.trim().toLowerCase()).firstOrNull;
    final p = Person(id: _id('own'), name: name.trim(), title: title.trim(), companyId: known?.id ?? company.trim(), city: city.trim(),
        email: email.trim(), phone: phone.trim(), dept: dept, rank: rank, mine: true);
    own.insert(0, p);
    _savePerson(p);
    return p;
  }

  void removePerson(Person p) {
    _mark();
    own.removeWhere((x) => x.id == p.id);
    saved.remove(p.id);
    tasks.removeWhere((t) => t.personId == p.id && !t.done);
    for (final s in sequences) {
      s.people.removeWhere((e) => e.personId == p.id);
    }
    for (final l in lists) {
      l.ids.remove(p.id);
    }
    _commit();
  }

  /// Reads contacts from CSV text with a header row. Returns (added, skipped).
  (int, int) importCsv(String text) {
    final rows = readCsv(text);
    if (rows.length < 2) return (0, 0);
    final head = rows.first.map((h) => h.toLowerCase()).toList();
    int col(List<String> names) => head.indexWhere(names.contains);
    final cName = col(['name', 'full name', 'contact']), cTitle = col(['title', 'job title', 'role']), cCompany = col(['company', 'account']);
    final cCity = col(['city', 'location']), cMail = col(['email', 'e-mail', 'work email']), cPhone = col(['phone', 'mobile', 'phone number']);
    if (cName < 0) return (0, rows.length - 1);
    _mark();
    String at(List<String> r, int i) => i < 0 || i >= r.length ? '' : r[i];
    var added = 0, skipped = 0;
    for (final r in rows.skip(1)) {
      final name = at(r, cName), mail = at(r, cMail).toLowerCase();
      final twin = people.any((p) => mail.isNotEmpty ? p.email.toLowerCase() == mail : p.name == name && companyName(p) == at(r, cCompany));
      if (name.isEmpty || twin) {
        skipped++;
        continue;
      }
      _makePerson(name, at(r, cTitle), at(r, cCompany), at(r, cCity), mail, at(r, cPhone), Dept.talent, Rank.member);
      added++;
    }
    _commit();
    return (added, skipped);
  }

  /// Saved contacts as CSV. Details that were never opened stay out.
  String exportCsv([Iterable<String>? ids]) => writeCsv([
        ['Name', 'Title', 'Company', 'City', 'Email', 'Phone', 'Match'],
        for (final p in people.where((p) => (ids ?? saved).contains(p.id)))
          [p.name, p.title, companyName(p), p.city, emailOpen(p) ? p.email : '', phoneOpen(p) ? p.phone : '', '${personScore(p).value}'],
      ]);

  // Lists
  SavedList addList(String name, SearchKind kind) {
    final l = SavedList(id: _id('list'), name: name.trim(), kind: kind);
    lists.add(l);
    _commit();
    return l;
  }

  void toggleInList(SavedList l, Iterable<String> ids, bool put) {
    for (final id in ids) {
      if (!put) {
        l.ids.remove(id);
      } else if (!l.ids.contains(id)) {
        l.ids.add(id);
        if (l.kind == SearchKind.people) _savePerson(person(id)!);
      }
    }
    _commit();
  }

  void renameList(SavedList l, String name) {
    l.name = name.trim();
    _commit();
  }

  void removeList(SavedList l) {
    _mark();
    lists.remove(l);
    automations.removeWhere((a) => a.effect == Effect.list && a.target == l.id);
    _commit();
  }

  void saveSearch(SavedSearch s) {
    searches.removeWhere((x) => x.name == s.name && x.kind == s.kind);
    searches.add(s);
    _commit();
  }

  void removeSearch(SavedSearch s) {
    searches.remove(s);
    _commit();
  }

  // Applications
  Application track(Job j, {Stage stage = Stage.saved}) {
    final had = applicationFor(j.id);
    if (had != null) return had;
    final a = Application(id: _id('app'), jobId: j.id, role: j.title, company: company(j.companyId)!.name, contactId: j.contactId, min: j.min, max: j.max,
        moves: [StageMove(Stage.saved, now())]);
    applications.add(a);
    _log(Kind.stage, '${a.role} added to the pipeline', personId: a.contactId, appId: a.id);
    if (stage != Stage.saved) _move(a, stage);
    _commit();
    return a;
  }

  Application addApplication({required String role, required String company, Stage stage = Stage.saved, int? min, int? max}) {
    final a = Application(id: _id('app'), role: role.trim(), company: company.trim(), min: min, max: max, moves: [StageMove(Stage.saved, now())]);
    applications.add(a);
    _log(Kind.stage, '${a.role} added to the pipeline', appId: a.id);
    if (stage != Stage.saved) _move(a, stage);
    _commit();
    return a;
  }

  void moveApplication(Application a, Stage s) {
    if (a.stage == s && a.open) return;
    _mark();
    _move(a, s);
    _commit();
  }

  void _move(Application a, Stage s) {
    a.closedAt = null;
    a.closedWhy = '';
    if (a.stage == s) return;
    a.moves.add(StageMove(s, now()));
    _log(Kind.stage, '${a.role} moved to ${s.label}', personId: a.contactId, appId: a.id);
    final t = switch (s) { Stage.applied => Trigger.reachedApplied, Stage.interview => Trigger.reachedInterview, Stage.offer => Trigger.reachedOffer, _ => null };
    if (t != null) _fire(t, person: person(a.contactId), app: a);
  }

  void closeApplication(Application a, String why) {
    _mark();
    a.closedAt = now();
    a.closedWhy = why;
    _log(Kind.stage, '${a.role} closed: ${why.toLowerCase()}', personId: a.contactId, appId: a.id);
    _commit();
  }

  void setNext(Application a, String next) {
    a.next = next.trim();
    _commit();
  }

  void removeApplication(Application a) {
    _mark();
    applications.remove(a);
    _commit();
  }

  void addNote(String text, {String? personId, String? appId}) {
    if (text.trim().isEmpty) return;
    _log(Kind.note, text.trim(), personId: personId, appId: appId);
    _commit();
  }

  // Sequences
  Sequence addSequence(String name, List<SequenceStep> steps) {
    final s = Sequence(id: _id('seq'), name: name.trim(), steps: steps);
    sequences.add(s);
    _commit();
    return s;
  }

  void saveSequence(Sequence s, String name, List<SequenceStep> steps) {
    s.name = name.trim();
    s.steps = steps;
    // Open tasks are made again from the new steps.
    tasks.removeWhere((t) => t.sequenceId == s.id && !t.done);
    for (final e in s.people.where((e) => e.state == EnrolState.active || e.state == EnrolState.paused)) {
      if (e.step >= steps.length) {
        e.state = EnrolState.finished;
      } else {
        _queue(s, e, 0);
      }
    }
    _commit();
  }

  void setSequenceActive(Sequence s, bool on) {
    s.active = on;
    _commit();
  }

  void removeSequence(Sequence s) {
    _mark();
    sequences.remove(s);
    tasks.removeWhere((t) => t.sequenceId == s.id && !t.done);
    automations.removeWhere((a) => a.effect == Effect.sequence && a.target == s.id);
    _commit();
  }

  /// Adds people who are not already in the sequence. Returns how many.
  int enrol(Sequence s, Iterable<String> ids) {
    final n = _enrol(s, ids);
    _commit();
    return n;
  }

  int _enrol(Sequence s, Iterable<String> ids) {
    var n = 0;
    for (final id in ids) {
      final p = person(id);
      if (p == null || s.steps.isEmpty || s.people.any((e) => e.personId == id)) continue;
      _savePerson(p);
      // Saving may have run an automation that already added this person.
      if (s.people.any((e) => e.personId == id)) continue;
      final e = Enrolment(id, 0, now());
      s.people.add(e);
      _queue(s, e, s.steps.first.wait);
      n++;
    }
    return n;
  }

  void _queue(Sequence s, Enrolment e, int wait) => tasks.add(Task(
      id: _id('task'), channel: s.steps[e.step].channel, title: '${s.name}, step ${e.step + 1}', due: addDays(now(), wait), personId: e.personId, sequenceId: s.id, step: e.step));

  void setEnrolment(Sequence s, Enrolment e, EnrolState state) {
    _mark();
    e.state = state;
    if (state == EnrolState.finished || state == EnrolState.replied) {
      tasks.removeWhere((t) => t.sequenceId == s.id && t.personId == e.personId && !t.done);
    }
    _commit();
  }

  // Tasks
  Task addTask(String title, {Channel channel = Channel.action, DateTime? due, String? personId, bool high = false}) {
    final t = Task(id: _id('task'), channel: channel, title: title.trim(), due: due ?? now(), personId: personId, high: high);
    tasks.add(t);
    _commit();
    return t;
  }

  /// Marks a task done, writes it to the history and moves its sequence on.
  void complete(Task t, {String outcome = '', String? log, Kind? kind}) {
    if (t.done) return;
    _mark();
    _complete(t, outcome: outcome, log: log, kind: kind);
    _commit();
  }

  void _complete(Task t, {String outcome = '', String? log, Kind? kind, bool write = true}) {
    t.doneAt = now();
    t.outcome = outcome;
    final p = person(t.personId);
    if (write) {
      _log(
        kind ?? switch (t.channel) { Channel.email => Kind.email, Channel.call => Kind.call, Channel.network => Kind.network, Channel.action => Kind.action },
        log ?? (t.channel == Channel.network && p != null ? 'Sent ${p.name} a LinkedIn note' : t.title),
        personId: t.personId,
      );
    }
    final s = sequence(t.sequenceId);
    final e = s?.people.where((e) => e.personId == t.personId).firstOrNull;
    if (s == null || e == null || e.state != EnrolState.active || e.step != t.step) return;
    e.step++;
    if (e.step >= s.steps.length) {
      e.state = EnrolState.finished;
    } else {
      _queue(s, e, s.steps[e.step].wait);
    }
  }

  void snooze(Task t, int days) {
    _mark();
    final from = daysBetween(now(), t.due) < 0 ? now() : t.due;
    t.due = addDays(from, days);
    _commit();
  }

  void removeTask(Task t) {
    _mark();
    tasks.remove(t);
    final s = sequence(t.sequenceId);
    // Removing a sequence step means this person skips it.
    final e = s?.people.where((e) => e.personId == t.personId && e.step == t.step && e.state == EnrolState.active).firstOrNull;
    if (s != null && e != null) {
      e.step++;
      e.step >= s.steps.length ? e.state = EnrolState.finished : _queue(s, e, s.steps[e.step].wait);
    }
    _commit();
  }

  /// Saves a call. With [again] the task stays open and moves to tomorrow.
  void logCall(Person p, {required String outcome, required int seconds, String note = '', Task? task, bool again = false}) {
    _mark();
    final text = 'Called ${p.name}: ${outcome.toLowerCase()}${seconds >= 60 ? ', ${count((seconds / 60).round(), 'minute')}' : ''}';
    if (task != null && !task.done && !again) {
      _complete(task, outcome: outcome, log: text, kind: Kind.call);
    } else {
      if (again) task?.due = addDays(now(), 1);
      _log(Kind.call, text, personId: p.id);
    }
    if (note.trim().isNotEmpty) _log(Kind.note, note.trim(), personId: p.id);
    _commit();
  }

  // Email
  Mail saveDraft({Mail? mail, required String personId, required String subject, required String body, Task? task}) {
    var m = mail;
    if (m == null) {
      m = Mail(id: _id('mail'), personId: personId, subject: subject, body: body, at: now(), sequenceId: task?.sequenceId, step: task?.step);
      mails.add(m);
    } else {
      m
        ..subject = subject
        ..body = body
        ..at = now();
    }
    _commit();
    return m;
  }

  /// The person confirms that the mail app sent it; JOBFLUX cannot see that.
  void markSent(Mail m, {Task? task}) {
    if (m.sent) return;
    _mark();
    m
      ..sent = true
      ..at = now();
    _log(Kind.email, 'Emailed ${person(m.personId)?.name ?? 'a contact'}', personId: m.personId);
    final t = task ?? tasks.where((t) => !t.done && t.channel == Channel.email && t.personId == m.personId && t.sequenceId != null && t.sequenceId == m.sequenceId && t.step == m.step).firstOrNull;
    if (t != null && !t.done) _complete(t, write: false);
    _commit();
  }

  void markReplied(Mail m) {
    if (m.repliedAt != null) return;
    _mark();
    m.repliedAt = now();
    final p = person(m.personId);
    _log(Kind.reply, '${p?.name ?? 'A contact'} replied', personId: m.personId);
    for (final s in sequences) {
      for (final e in s.people.where((e) => e.personId == m.personId && (e.state == EnrolState.active || e.state == EnrolState.paused))) {
        e.state = EnrolState.replied;
        tasks.removeWhere((t) => t.sequenceId == s.id && t.personId == m.personId && !t.done);
      }
    }
    if (p != null) _fire(Trigger.replied, person: p);
    _commit();
  }

  void removeMail(Mail m) {
    _mark();
    mails.remove(m);
    _commit();
  }

  // Interviews
  Interview addInterview({required String title, required DateTime at, int minutes = 45, MeetKind kind = MeetKind.video, String? appId, String? personId}) {
    final i = Interview(id: _id('meet'), title: title.trim(), at: at, minutes: minutes, kind: kind, appId: appId, personId: personId, prep: [
      Prep('Read the job text again'),
      Prep('Prepare two questions to ask'),
      Prep(kind == MeetKind.office ? 'Plan the route' : kind == MeetKind.video ? 'Test camera and microphone' : 'Find a quiet place'),
    ]);
    interviews.add(i);
    _log(Kind.interview, 'Planned: ${i.title}', personId: personId, appId: appId);
    _commit();
    return i;
  }

  void togglePrep(Prep p) {
    p.done = !p.done;
    _commit();
  }

  void addPrep(Interview i, String text) {
    if (text.trim().isEmpty) return;
    i.prep.add(Prep(text.trim()));
    _commit();
  }

  void setInterviewNotes(Interview i, String v) {
    i.notes = v;
    _commit();
  }

  void removeInterview(Interview i) {
    _mark();
    interviews.remove(i);
    _commit();
  }

  // Automations
  void addAutomation({required Trigger trigger, required Effect effect, required String target, int wait = 0}) {
    automations.add(Automation(id: _id('rule'), trigger: trigger, effect: effect, target: target, wait: wait));
    _commit();
  }

  void setAutomation(Automation a, bool on) {
    a.on = on;
    _commit();
  }

  void removeAutomation(Automation a) {
    _mark();
    automations.remove(a);
    _commit();
  }

  bool _firing = false;

  /// Runs matching automations. One rule never sets off another.
  void _fire(Trigger t, {Person? person, Application? app}) {
    if (_firing) return;
    _firing = true;
    for (final a in automations.where((a) => a.on && a.trigger == t).toList()) {
      switch (a.effect) {
        case Effect.task:
          final text = a.target
              .replaceAll('{role}', app?.role ?? 'the role')
              .replaceAll('{company}', app?.company ?? (person == null ? 'the company' : companyName(person)))
              .replaceAll('{first}', person?.first ?? 'the contact');
          tasks.add(Task(id: _id('task'), channel: Channel.action, title: text, due: addDays(now(), a.wait), personId: person?.id));
        case Effect.list:
          final l = list(a.target);
          if (l == null || person == null || l.ids.contains(person.id)) continue;
          l.ids.add(person.id);
          saved.add(person.id);
        case Effect.sequence:
          final s = sequence(a.target);
          if (s == null || person == null || _enrol(s, [person.id]) == 0) continue;
      }
      a.runs++;
    }
    _firing = false;
  }

  // ---- storage -------------------------------------------------------------

  void _reset() => _load({'v': 1});

  Map<String, dynamic> toJson() => {
        'v': 1, 'welcomed': welcomed, 'me': me, 'goal': goal.toJson(), 'budget': budget, 'month': _month, 'spent': _spent, 'next': _next,
        'own': [for (final x in own) x.toJson()], 'apps': [for (final x in applications) x.toJson()],
        'seqs': [for (final x in sequences) x.toJson()], 'tasks': [for (final x in tasks) x.toJson()], 'mails': [for (final x in mails) x.toJson()],
        'history': [for (final x in history) x.toJson()], 'meets': [for (final x in interviews) x.toJson()], 'lists': [for (final x in lists) x.toJson()],
        'rules': [for (final x in automations) x.toJson()], 'searches': [for (final x in searches) x.toJson()],
        'saved': [...saved], 'companies': [...savedCompanies], 'email': [..._email], 'phone': [..._phone],
      };

  void _load(Map<String, dynamic> j) {
    Set<String> ids(String k) => {...(j[k] as List? ?? const []).cast<String>()};
    // Read into locals first: a broken entry must not leave half a workspace.
    final own = maps(j['own']).map(Person.fromJson).toList(), apps = maps(j['apps']).map(Application.fromJson).toList();
    final seqs = maps(j['seqs']).map(Sequence.fromJson).toList(), tasks = maps(j['tasks']).map(Task.fromJson).toList();
    final mails = maps(j['mails']).map(Mail.fromJson).toList(), history = maps(j['history']).map(Activity.fromJson).toList();
    final meets = maps(j['meets']).map(Interview.fromJson).toList(), lists = maps(j['lists']).map(SavedList.fromJson).toList();
    final rules = maps(j['rules']).map(Automation.fromJson).toList(), searches = maps(j['searches']).map(SavedSearch.fromJson).toList();
    final goal = j['goal'] is Map ? Goal.fromJson((j['goal'] as Map).cast<String, dynamic>()) : const Goal();
    welcomed = j['welcomed'] == true;
    me = j['me'] as String? ?? '';
    this.goal = goal;
    budget = j['budget'] as int? ?? 50;
    _month = j['month'] as String? ?? '';
    _spent = j['spent'] as int? ?? 0;
    _next = j['next'] as int? ?? 1;
    this.own = own;
    applications = apps;
    sequences = seqs;
    this.tasks = tasks;
    this.mails = mails;
    this.history = history;
    interviews = meets;
    this.lists = lists;
    automations = rules;
    this.searches = searches;
    saved = ids('saved');
    savedCompanies = ids('companies');
    _email = ids('email');
    _phone = ids('phone');
    _scores.clear();
  }
}
