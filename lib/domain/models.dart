// Plain data. Nothing in this file knows about Flutter or storage.

T _pick<T extends Enum>(List<T> all, Object? name, T or) => all.where((e) => e.name == name).firstOrNull ?? or;
DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
String _iso(DateTime d) => d.toUtc().toIso8601String();
List<Map<String, dynamic>> maps(Object? v) => [for (final e in (v as List? ?? const [])) if (e is Map) e.cast<String, dynamic>()];

enum Dept {
  talent('Talent & people'), engineering('Engineering'), design('Design'), product('Product'), data('Data'), marketing('Marketing');
  const Dept(this.label);
  final String label;
}

enum Rank {
  chief('C-level'), vp('VP'), director('Director'), manager('Manager'), lead('Lead'), member('Individual');
  const Rank(this.label);
  final String label;
}

enum JobLevel {
  junior('Junior'), mid('Mid'), senior('Senior'), lead('Lead');
  const JobLevel(this.label);
  final String label;
}

enum WorkMode {
  remote('Remote'), hybrid('Hybrid'), office('On-site');
  const WorkMode(this.label);
  final String label;
}

class Person {
  const Person({
    required this.id, required this.name, required this.title, required this.dept, required this.rank,
    required this.companyId, required this.city, required this.email, required this.phone, this.mine = false,
  });
  final String id, name, title, companyId, city, email, phone;
  final Dept dept;
  final Rank rank;

  /// Added by hand or imported, so its details are already known.
  final bool mine;
  String get first => name.split(' ').first;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'title': title, 'dept': dept.name, 'rank': rank.name, 'company': companyId,
        'city': city, 'email': email, 'phone': phone,
      };
  factory Person.fromJson(Map<String, dynamic> j) => Person(
        id: j['id'] as String, name: j['name'] as String, title: j['title'] as String? ?? '',
        dept: _pick(Dept.values, j['dept'], Dept.talent), rank: _pick(Rank.values, j['rank'], Rank.member),
        companyId: j['company'] as String? ?? '', city: j['city'] as String? ?? '', email: j['email'] as String? ?? '',
        phone: j['phone'] as String? ?? '', mine: true,
      );
}

class Company {
  const Company({
    required this.id, required this.name, required this.industry, required this.city, required this.size,
    required this.founded, required this.growth, required this.about, required this.stack, required this.signals,
  });
  final String id, name, industry, city, about;
  final int size, founded;

  /// Headcount change over twelve months, in percent.
  final int growth;
  final List<String> stack, signals;
}

class Job {
  const Job({
    required this.id, required this.companyId, required this.title, required this.dept, required this.level,
    required this.mode, required this.city, required this.min, required this.max, required this.skills,
    required this.age, required this.contactId, required this.about,
  });
  final String id, companyId, title, city, contactId, about;
  final Dept dept;
  final JobLevel level;
  final WorkMode mode;
  final int min, max, age;
  final List<String> skills;
}

enum Stage {
  saved('Saved'), applied('Applied'), screening('Screening'), interview('Interview'), offer('Offer'), accepted('Accepted');
  const Stage(this.label);
  final String label;
}

class StageMove {
  const StageMove(this.stage, this.at);
  final Stage stage;
  final DateTime at;
}

class Application {
  Application({
    required this.id, this.jobId, required this.role, required this.company, this.contactId, this.min, this.max,
    required this.moves, this.next = '', this.closedAt, this.closedWhy = '', this.sample = false,
  });
  final String id;
  final String? jobId, contactId;
  final String role, company;
  final int? min, max;
  final List<StageMove> moves;
  String next, closedWhy;
  DateTime? closedAt;
  final bool sample;
  Stage get stage => moves.last.stage;
  DateTime get since => moves.last.at;
  bool get open => closedAt == null;

  /// The furthest stage reached, even if the card was moved back.
  Stage get furthest => moves.map((m) => m.stage).reduce((a, b) => a.index >= b.index ? a : b);

  Map<String, dynamic> toJson() => {
        'id': id, 'job': jobId, 'role': role, 'company': company, 'contact': contactId, 'min': min, 'max': max,
        'moves': [for (final m in moves) {'s': m.stage.name, 'at': _iso(m.at)}],
        'next': next, 'closed': closedAt == null ? null : _iso(closedAt!), 'why': closedWhy, 'sample': sample,
      };
  factory Application.fromJson(Map<String, dynamic> j) => Application(
        id: j['id'] as String, jobId: j['job'] as String?, role: j['role'] as String, company: j['company'] as String,
        contactId: j['contact'] as String?, min: j['min'] as int?, max: j['max'] as int?,
        moves: [for (final m in maps(j['moves'])) StageMove(_pick(Stage.values, m['s'], Stage.saved), _date(m['at'])!)],
        next: j['next'] as String? ?? '', closedAt: _date(j['closed']), closedWhy: j['why'] as String? ?? '',
        sample: j['sample'] == true,
      );
}

enum Channel {
  email('Email'), call('Call'), network('LinkedIn'), action('To-do');
  const Channel(this.label);
  final String label;
}

class SequenceStep {
  const SequenceStep(this.channel, this.wait, {this.subject = '', this.body = ''});
  final Channel channel;

  /// Days to wait after the step before it.
  final int wait;
  final String subject, body;
  Map<String, dynamic> toJson() => {'c': channel.name, 'w': wait, 's': subject, 'b': body};
  factory SequenceStep.fromJson(Map<String, dynamic> j) => SequenceStep(
      _pick(Channel.values, j['c'], Channel.action), j['w'] as int? ?? 0,
      subject: j['s'] as String? ?? '', body: j['b'] as String? ?? '');
}

enum EnrolState {
  active('Active'), paused('Paused'), replied('Replied'), finished('Finished');
  const EnrolState(this.label);
  final String label;
}

class Enrolment {
  Enrolment(this.personId, this.step, this.at, [this.state = EnrolState.active]);
  final String personId;
  int step;
  final DateTime at;
  EnrolState state;
  Map<String, dynamic> toJson() => {'p': personId, 'i': step, 'at': _iso(at), 's': state.name};
  factory Enrolment.fromJson(Map<String, dynamic> j) =>
      Enrolment(j['p'] as String, j['i'] as int, _date(j['at'])!, _pick(EnrolState.values, j['s'], EnrolState.active));
}

class Sequence {
  Sequence({required this.id, required this.name, required this.steps, this.active = true, List<Enrolment>? people, this.sample = false})
      : people = people ?? [];
  final String id;
  String name;
  List<SequenceStep> steps;
  bool active;
  final List<Enrolment> people;
  final bool sample;
  int get length => steps.fold(0, (a, s) => a + s.wait);
  int inState(EnrolState s) => people.where((e) => e.state == s).length;
  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'active': active, 'sample': sample,
        'steps': [for (final s in steps) s.toJson()], 'people': [for (final e in people) e.toJson()],
      };
  factory Sequence.fromJson(Map<String, dynamic> j) => Sequence(
        id: j['id'] as String, name: j['name'] as String, active: j['active'] != false, sample: j['sample'] == true,
        steps: maps(j['steps']).map(SequenceStep.fromJson).toList(), people: maps(j['people']).map(Enrolment.fromJson).toList(),
      );
}

class Task {
  Task({
    required this.id, required this.channel, required this.title, required this.due, this.personId, this.sequenceId,
    this.step, this.doneAt, this.outcome = '', this.high = false, this.sample = false,
  });
  final String id, title;
  final Channel channel;
  final String? personId, sequenceId;
  final int? step;
  DateTime due;
  DateTime? doneAt;
  String outcome;
  final bool high, sample;
  bool get done => doneAt != null;
  Map<String, dynamic> toJson() => {
        'id': id, 'c': channel.name, 'title': title, 'due': _iso(due), 'p': personId, 'seq': sequenceId, 'step': step,
        'done': doneAt == null ? null : _iso(doneAt!), 'out': outcome, 'high': high, 'sample': sample,
      };
  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String, channel: _pick(Channel.values, j['c'], Channel.action), title: j['title'] as String,
        due: _date(j['due'])!, personId: j['p'] as String?, sequenceId: j['seq'] as String?, step: j['step'] as int?,
        doneAt: _date(j['done']), outcome: j['out'] as String? ?? '', high: j['high'] == true, sample: j['sample'] == true,
      );
}

class Mail {
  Mail({
    required this.id, required this.personId, required this.subject, required this.body, required this.at, this.sent = false,
    this.repliedAt, this.sequenceId, this.step, this.sample = false,
  });
  final String id, personId;
  String subject, body;
  DateTime at;
  bool sent;
  DateTime? repliedAt;
  final String? sequenceId;
  final int? step;
  final bool sample;
  Map<String, dynamic> toJson() => {
        'id': id, 'p': personId, 's': subject, 'b': body, 'at': _iso(at), 'sent': sent,
        'reply': repliedAt == null ? null : _iso(repliedAt!), 'seq': sequenceId, 'step': step, 'sample': sample,
      };
  factory Mail.fromJson(Map<String, dynamic> j) => Mail(
        id: j['id'] as String, personId: j['p'] as String, subject: j['s'] as String, body: j['b'] as String,
        at: _date(j['at'])!, sent: j['sent'] == true, repliedAt: _date(j['reply']), sequenceId: j['seq'] as String?,
        step: j['step'] as int?, sample: j['sample'] == true,
      );
}

enum Kind { note, email, reply, call, network, stage, interview, saved, action }

/// One line in the history of the workspace.
class Activity {
  const Activity(this.kind, this.at, this.text, {this.personId, this.appId, this.sample = false});
  final Kind kind;
  final DateTime at;
  final String text;
  final String? personId, appId;
  final bool sample;
  Map<String, dynamic> toJson() => {'k': kind.name, 'at': _iso(at), 't': text, 'p': personId, 'a': appId, 'sample': sample};
  factory Activity.fromJson(Map<String, dynamic> j) => Activity(_pick(Kind.values, j['k'], Kind.note), _date(j['at'])!, j['t'] as String,
      personId: j['p'] as String?, appId: j['a'] as String?, sample: j['sample'] == true);
}

enum MeetKind {
  phone('Phone'), video('Video'), office('On-site');
  const MeetKind(this.label);
  final String label;
}

class Prep {
  Prep(this.text, [this.done = false]);
  final String text;
  bool done;
}

class Interview {
  Interview({required this.id, required this.title, required this.at, this.minutes = 45, this.kind = MeetKind.video, this.appId,
      this.personId, List<Prep>? prep, this.notes = '', this.sample = false}) : prep = prep ?? [];
  final String id, title;
  final DateTime at;
  final int minutes;
  final MeetKind kind;
  final String? appId, personId;
  final List<Prep> prep;
  String notes;
  final bool sample;
  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'at': _iso(at), 'min': minutes, 'kind': kind.name, 'app': appId, 'p': personId,
        'prep': [for (final p in prep) {'t': p.text, 'd': p.done}], 'notes': notes, 'sample': sample,
      };
  factory Interview.fromJson(Map<String, dynamic> j) => Interview(
        id: j['id'] as String, title: j['title'] as String, at: _date(j['at'])!, minutes: j['min'] as int? ?? 45,
        kind: _pick(MeetKind.values, j['kind'], MeetKind.video), appId: j['app'] as String?, personId: j['p'] as String?,
        prep: [for (final p in maps(j['prep'])) Prep(p['t'] as String, p['d'] == true)], notes: j['notes'] as String? ?? '',
        sample: j['sample'] == true,
      );
}

enum SearchKind {
  people('People'), companies('Companies'), jobs('Jobs');
  const SearchKind(this.label);
  final String label;
}

class SavedList {
  SavedList({required this.id, required this.name, required this.kind, List<String>? ids, this.sample = false}) : ids = ids ?? [];
  final String id;
  String name;
  final SearchKind kind;
  final List<String> ids;
  final bool sample;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'kind': kind.name, 'ids': ids, 'sample': sample};
  factory SavedList.fromJson(Map<String, dynamic> j) => SavedList(id: j['id'] as String, name: j['name'] as String,
      kind: _pick(SearchKind.values, j['kind'], SearchKind.people), ids: (j['ids'] as List).cast<String>().toList(), sample: j['sample'] == true);
}

enum Trigger {
  contactSaved('A contact is saved'), reachedApplied('An application reaches Applied'),
  reachedInterview('An application reaches Interview'), reachedOffer('An application reaches Offer'), replied('A reply is marked');
  const Trigger(this.label);
  final String label;
}

enum Effect {
  task('Create a to-do'), list('Add the contact to a list'), sequence('Add the contact to a sequence');
  const Effect(this.label);
  final String label;
}

class Automation {
  Automation({required this.id, required this.trigger, required this.effect, required this.target, this.wait = 0, this.on = true,
      this.runs = 0, this.sample = false});
  final String id;
  final Trigger trigger;
  final Effect effect;

  /// The to-do text, or the id of the list or sequence.
  final String target;
  final int wait;
  bool on;
  int runs;
  final bool sample;
  Map<String, dynamic> toJson() => {'id': id, 't': trigger.name, 'e': effect.name, 'x': target, 'w': wait, 'on': on, 'runs': runs, 'sample': sample};
  factory Automation.fromJson(Map<String, dynamic> j) => Automation(id: j['id'] as String, trigger: _pick(Trigger.values, j['t'], Trigger.replied),
      effect: _pick(Effect.values, j['e'], Effect.task), target: j['x'] as String, wait: j['w'] as int? ?? 0, on: j['on'] != false,
      runs: j['runs'] as int? ?? 0, sample: j['sample'] == true);
}

/// What the person is looking for. Scores are worked out from this.
class Goal {
  const Goal({this.dept = Dept.engineering, this.level = JobLevel.mid, this.modes = const {WorkMode.remote, WorkMode.hybrid},
      this.cities = const {}, this.skills = const {}, this.minPay = 45, this.weights = const {}});
  final Dept dept;
  final JobLevel level;
  final Set<WorkMode> modes;
  final Set<String> cities, skills;
  final int minPay;

  /// How much each reason counts, 0 to 3. Missing means 2.
  final Map<String, int> weights;
  int weight(String k) => weights[k] ?? 2;

  Goal copyWith({Dept? dept, JobLevel? level, Set<WorkMode>? modes, Set<String>? cities, Set<String>? skills, int? minPay, Map<String, int>? weights}) =>
      Goal(dept: dept ?? this.dept, level: level ?? this.level, modes: modes ?? this.modes, cities: cities ?? this.cities,
          skills: skills ?? this.skills, minPay: minPay ?? this.minPay, weights: weights ?? this.weights);

  Map<String, dynamic> toJson() => {
        'dept': dept.name, 'level': level.name, 'modes': [for (final m in modes) m.name], 'cities': [...cities], 'skills': [...skills],
        'pay': minPay, 'weights': weights,
      };
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        dept: _pick(Dept.values, j['dept'], Dept.engineering), level: _pick(JobLevel.values, j['level'], JobLevel.mid),
        modes: {for (final m in (j['modes'] as List? ?? const [])) _pick(WorkMode.values, m, WorkMode.remote)},
        cities: {...(j['cities'] as List? ?? const []).cast<String>()}, skills: {...(j['skills'] as List? ?? const []).cast<String>()},
        minPay: j['pay'] as int? ?? 45, weights: (j['weights'] as Map? ?? const {}).cast<String, int>(),
      );
}
