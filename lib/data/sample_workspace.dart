import '../core/format.dart';
import '../domain/models.dart';
import 'directory.dart';

const starterSteps = [
  SequenceStep(Channel.email, 0,
      subject: 'My next role in {field} at {company}',
      body: 'Hi {first},\n\nI am looking for my next {field} role and {company} is on my short list.\n\nWho is the right person to talk to about openings on your team?\n\nRegards,\n{me}'),
  SequenceStep(Channel.network, 2, body: 'Hi {first}, I sent you a short note about {company} and would be glad to connect here too.'),
  SequenceStep(Channel.email, 3,
      subject: 'Following up',
      body: 'Hi {first},\n\nI know weeks fill up fast, so I am bringing my last note back to the top.\n\nIf now is a bad time, tell me when to come back and I will.\n\nAll the best,\n{me}'),
  SequenceStep(Channel.call, 4, body: 'Ask who leads the {role} and whether the team is hiring this quarter.'),
];

const _referral = [
  SequenceStep(Channel.network, 0, body: 'Hi {first}, your path at {company} is close to the one I hope to take. Glad to connect.'),
  SequenceStep(Channel.email, 3,
      subject: 'One question about working at {company}',
      body: 'Hi {first},\n\nYour path to {title} is close to the one I hope to take.\n\nWhat would you focus on first if you were in my place?\n\nAll the best,\n{me}'),
  SequenceStep(Channel.action, 5, body: 'Send {first} a thank-you, whatever the answer was.'),
];

/// Everything the sample adds to a new workspace. Dates follow [now].
class Sample {
  Sample(DateTime now, Directory d) {
    DateTime at(int day, [int h = 10, int m = 0]) {
      final x = addDays(now, day);
      return DateTime(x.year, x.month, x.day, h, m);
    }

    // Interviews happen on working days.
    DateTime work(int day, int h, [int m = 0]) {
      final x = at(day, h, m);
      return x.weekday > 5 ? addDays(x, 8 - x.weekday) : x;
    }

    // Past entries never land after "now" when the app is opened early.
    DateTime past(int day, [int h = 10, int m = 0]) => day == 0 ? now.subtract(const Duration(minutes: 40)) : at(-day, h, m);
    String p(String name) => d.people.firstWhere((x) => x.name == name).id;
    Job j(String company, String title) => d.jobs.firstWhere((x) => x.companyId == company && x.title == title);

    void app(String id, Job job, List<(Stage, int)> path, {String next = '', String? closed}) {
      final c = d.companies.firstWhere((c) => c.id == job.companyId);
      applications.add(Application(
        id: id, jobId: job.id, role: job.title, company: c.name, contactId: job.contactId, min: job.min, max: job.max, sample: true,
        moves: [for (final (s, ago) in path) StageMove(s, past(ago, 9 + s.index))], next: next,
        closedAt: closed == null ? null : past(path.last.$2 - 2), closedWhy: closed ?? '',
      ));
      for (final (s, ago) in path) {
        history.add(Activity(Kind.stage, past(ago, 9 + s.index), '${job.title} moved to ${s.label}', personId: job.contactId, appId: id, sample: true));
      }
    }

    app('a1', j('cobblepay', 'Senior Flutter Developer'), [(Stage.saved, 24), (Stage.applied, 22), (Stage.screening, 15), (Stage.interview, 6)], next: 'Technical interview with Yanis');
    app('a2', j('northpier', 'Flutter Engineer'), [(Stage.saved, 19), (Stage.applied, 18), (Stage.screening, 9), (Stage.interview, 3)], next: 'Prepare a clinic app walkthrough');
    app('a3', j('marrow', 'Mobile Engineer'), [(Stage.saved, 27), (Stage.applied, 26), (Stage.screening, 20), (Stage.interview, 12), (Stage.offer, 2)], next: 'Answer the offer by Friday');
    app('a4', j('sorrel', 'Flutter Game Developer'), [(Stage.saved, 10), (Stage.applied, 8), (Stage.screening, 3)], next: 'Call with Lina about the studio');
    app('a5', j('tidelock', 'Frontend Engineer'), [(Stage.saved, 9), (Stage.applied, 7)], next: 'Follow up with Mateus');
    app('a6', j('halden', 'Full-stack Developer'), [(Stage.saved, 6), (Stage.applied, 5)], next: 'Send portfolio link');
    app('a7', j('fernway', 'React Developer'), [(Stage.saved, 5), (Stage.applied, 4)]);
    app('a8', j('brindle', 'Senior Web Engineer'), [(Stage.saved, 2)], next: 'Rewrite the first page of the CV');
    app('a9', j('oatlight', 'Creative Developer'), [(Stage.saved, 1)]);
    app('a10', j('quillbank', 'Java Developer'), [(Stage.saved, 28), (Stage.applied, 27), (Stage.screening, 21)], closed: 'Not the right fit');

    final hello = Sequence(id: 's1', name: 'First hello', steps: [...starterSteps], sample: true);
    final advice = Sequence(id: 's2', name: 'Ask for advice', steps: [..._referral], sample: true);
    sequences.addAll([hello, advice]);

    // person, days since start, steps done, state
    void run(Sequence s, String name, int ago, int done, EnrolState state, {int? due}) {
      final id = p(name);
      saved.add(id);
      email.add(id);
      s.people.add(Enrolment(id, done, past(ago), state));
      var day = ago;
      final who = d.people.firstWhere((x) => x.id == id);
      final c = d.companies.firstWhere((c) => c.id == who.companyId);
      for (var i = 0; i < done; i++) {
        final step = s.steps[i];
        day -= i == 0 ? 0 : step.wait;
        final when = past(day < 0 ? 0 : day, 9 + i, 20);
        if (step.channel == Channel.email) {
          mails.add(Mail(id: 'm${mails.length}', personId: id, at: when, sent: true, sequenceId: s.id, step: i, sample: true,
              subject: step.subject.replaceAll('{company}', c.name).replaceAll('{field}', 'engineering'),
              body: step.body.replaceAll('{first}', who.first).replaceAll('{company}', c.name).replaceAll('{field}', 'engineering')
                  .replaceAll('{title}', who.title).replaceAll('\n{me}', ''),
              repliedAt: state == EnrolState.replied && i == done - 1 ? when.add(const Duration(hours: 5)) : null));
          history.add(Activity(Kind.email, when, 'Emailed ${who.name}', personId: id, sample: true));
          if (state == EnrolState.replied && i == done - 1) {
            history.add(Activity(Kind.reply, when.add(const Duration(hours: 5)), '${who.name} replied', personId: id, sample: true));
          }
        } else {
          history.add(Activity(step.channel == Channel.call ? Kind.call : step.channel == Channel.network ? Kind.network : Kind.action, when,
              step.channel == Channel.call ? 'Called ${who.name}: left a message' : step.channel == Channel.network ? 'Sent ${who.name} a LinkedIn note' : 'Thanked ${who.name}',
              personId: id, sample: true));
        }
      }
      if (state == EnrolState.active) {
        final step = s.steps[done];
        tasks.add(Task(id: 't${tasks.length}', channel: step.channel, title: '${s.name}, step ${done + 1}', personId: id, sequenceId: s.id,
            step: done, due: at(due ?? 0, 9), sample: true));
      }
    }

    run(hello, 'Yanis Belkacem', 23, 1, EnrolState.replied);
    run(hello, 'Laia Ferrer', 26, 3, EnrolState.replied);
    run(hello, 'Tom Whitlock', 18, 1, EnrolState.replied);
    run(hello, 'Declan Hughes', 25, 4, EnrolState.finished);
    run(hello, 'Mateus Rocha', 7, 2, EnrolState.active);
    run(hello, 'Noor Haddad', 4, 1, EnrolState.active, due: 0);
    run(hello, 'Dev Malhotra', 0, 0, EnrolState.active);
    run(advice, 'Meriem Ayari', 13, 2, EnrolState.replied);
    run(advice, 'Greta Nilsen', 3, 1, EnrolState.active);
    run(advice, 'Theo Blanc', 11, 3, EnrolState.finished);

    phone.addAll([p('Yanis Belkacem'), p('Lina Farouk')]);
    saved.addAll([p('Lina Farouk'), p('Pau Soler'), p('Amara Osei')]);
    companies.addAll(['marrow', 'sorrel', 'cobblepay']);

    tasks.addAll([
      Task(id: 't90', channel: Channel.call, title: 'Call about the studio and team', personId: p('Lina Farouk'), due: at(0, 15), high: true, sample: true),
      Task(id: 't91', channel: Channel.action, title: 'Compare the Marrow Maps offer with my list', due: at(-1, 9), high: true, sample: true),
      Task(id: 't92', channel: Channel.action, title: 'Update the case study on my portfolio', due: at(2, 9), sample: true),
      Task(id: 't93', channel: Channel.action, title: 'Ask Laia about the start date', personId: p('Laia Ferrer'), due: at(1, 11), sample: true),
    ]);
    history.addAll([
      Activity(Kind.call, past(9, 14), 'Called Yanis Belkacem: talked for 12 minutes', personId: p('Yanis Belkacem'), appId: 'a1', sample: true),
      Activity(Kind.call, past(14, 11), 'Called Pau Soler: left a message', personId: p('Pau Soler'), sample: true),
      Activity(Kind.interview, past(12, 11), 'Interview with Marrow Maps', personId: p('Laia Ferrer'), appId: 'a3', sample: true),
      Activity(Kind.note, past(5, 17), 'Yanis cares most about release habits. Bring the CI example.', personId: p('Yanis Belkacem'), appId: 'a1', sample: true),
    ]);
    interviews.addAll([
      Interview(id: 'i1', title: 'Technical interview, Cobble Pay', at: work(1, 14, 30), minutes: 60, appId: 'a1', personId: p('Yanis Belkacem'), sample: true,
          prep: [Prep('Read the job text again', true), Prep('Prepare two questions about releases'), Prep('Test camera and microphone')]),
      Interview(id: 'i2', title: 'Team meeting, Northpier Health', at: work(4, 10), minutes: 45, kind: MeetKind.office, appId: 'a2', personId: p('Tom Whitlock'), sample: true,
          prep: [Prep('Plan the route'), Prep('Print the app walkthrough')]),
      Interview(id: 'i0', title: 'First interview, Marrow Maps', at: at(-12, 11), appId: 'a3', personId: p('Laia Ferrer'), sample: true, notes: 'Friendly team. Offline maps are the hard part.'),
    ]);
    lists.addAll([
      SavedList(id: 'l1', name: 'Flutter teams', kind: SearchKind.companies, ids: ['cobblepay', 'marrow', 'northpier', 'sorrel'], sample: true),
      SavedList(id: 'l2', name: 'People who know my work', kind: SearchKind.people, ids: [p('Meriem Ayari'), p('Theo Blanc'), p('Laia Ferrer')], sample: true),
      SavedList(id: 'l3', name: 'Remote only', kind: SearchKind.jobs, ids: [j('marrow', 'Mobile Engineer').id, j('sorrel', 'Flutter Game Developer').id, j('oatlight', 'Creative Developer').id], sample: true),
    ]);
    automations.addAll([
      Automation(id: 'r1', trigger: Trigger.reachedApplied, effect: Effect.task, target: 'Follow up on {role} at {company}', wait: 5, runs: 7, sample: true),
      Automation(id: 'r2', trigger: Trigger.reachedInterview, effect: Effect.task, target: 'Prepare questions for {company}', wait: 1, runs: 3, sample: true),
      Automation(id: 'r3', trigger: Trigger.replied, effect: Effect.list, target: 'l2', on: false, sample: true),
    ]);
  }

  final applications = <Application>[], sequences = <Sequence>[], tasks = <Task>[], mails = <Mail>[], history = <Activity>[];
  final interviews = <Interview>[], lists = <SavedList>[], automations = <Automation>[];
  final saved = <String>{}, email = <String>{}, phone = <String>{}, companies = <String>{};
}
