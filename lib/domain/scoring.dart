import 'models.dart';

class Reason {
  const Reason(this.key, this.text, this.share);
  final String key, text;

  /// 0 to 1: how well this part fits.
  final double share;
}

class Score {
  const Score(this.value, this.reasons);
  final int value;
  final List<Reason> reasons;
  String get label => value >= 80 ? 'Excellent' : value >= 60 ? 'Good' : value >= 40 ? 'Fair' : 'Low';
}

/// The parts of a score, with the name shown on the score page.
const jobReasons = {'dept': 'Field', 'level': 'Level', 'place': 'Place and mode', 'skills': 'Skills', 'pay': 'Pay'};
const peopleReasons = {'role': 'Hiring role', 'rank': 'Seniority', 'openings': 'Open roles in your field'};

Score _sum(Goal g, List<Reason> r) {
  var got = 0.0, all = 0.0;
  for (final x in r) {
    final w = g.weight(x.key);
    got += w * x.share;
    all += w;
  }
  return Score(all == 0 ? 0 : (got / all * 100).round(), r);
}

Score scoreJob(Job j, Goal g) {
  final gap = (j.level.index - g.level.index).abs();
  final modeOk = g.modes.isEmpty || g.modes.contains(j.mode);
  final cityOk = g.cities.isEmpty || g.cities.contains(j.city) || j.mode == WorkMode.remote;
  final hits = j.skills.where((s) => g.skills.contains(s)).toList();
  return _sum(g, [
    Reason('dept', j.dept == g.dept ? 'In your field' : '${j.dept.label}, not ${g.dept.label.toLowerCase()}', j.dept == g.dept ? 1 : 0),
    Reason('level', gap == 0 ? '${j.level.label} level, as you asked' : '${j.level.label} level, you asked for ${g.level.label.toLowerCase()}',
        gap == 0 ? 1 : gap == 1 ? .5 : 0),
    Reason('place', '${j.mode.label} in ${j.city}', (modeOk ? .5 : 0) + (cityOk ? .5 : 0)),
    Reason('skills', g.skills.isEmpty ? 'Add your skills to compare them' : hits.isEmpty ? 'None of your skills listed' : 'Uses ${hits.join(', ')}',
        g.skills.isEmpty ? .5 : (hits.length / (j.skills.length * .6)).clamp(0, 1).toDouble()),
    Reason('pay', j.max >= g.minPay ? 'Pays up to €${j.max}k' : 'Tops out at €${j.max}k, below €${g.minPay}k',
        j.max >= g.minPay ? 1 : (j.max / g.minPay * .6)),
  ]);
}

Score scorePerson(Person p, Goal g, List<Job> companyJobs) {
  final open = companyJobs.where((j) => j.dept == g.dept).length;
  final role = p.dept == Dept.talent || p.dept == g.dept;
  final rank = switch (p.rank) { Rank.manager || Rank.lead || Rank.director => 1.0, Rank.vp => .7, Rank.member => p.dept == Dept.talent ? 1.0 : .4, Rank.chief => .4 };
  return _sum(g, [
    Reason('role', p.dept == Dept.talent ? 'Runs hiring' : role ? 'Leads your field' : 'Works in ${p.dept.label.toLowerCase()}', role ? 1 : .15),
    Reason('rank', '${p.rank.label}${rank == 1 ? ', close to the decision' : rank > .5 ? ', a step above the team' : ', further from the decision'}', rank),
    Reason('openings', open == 0 ? 'No open ${g.dept.label.toLowerCase()} role now' : '$open open ${g.dept.label.toLowerCase()} ${open == 1 ? 'role' : 'roles'}',
        open == 0 ? 0 : open == 1 ? .8 : 1),
  ]);
}

/// A company is as good as its best open job, with a little for growth.
Score scoreCompany(Company c, Goal g, List<Job> jobs) {
  final best = jobs.isEmpty ? null : jobs.map((j) => (j, scoreJob(j, g))).reduce((a, b) => a.$2.value >= b.$2.value ? a : b);
  final grow = ((c.growth + 5) / 35).clamp(0, 1).toDouble();
  final top = (best?.$2.value ?? 0) / 100;
  return Score((top * 85 + grow * 15).round(), [
    Reason('job', best == null ? 'No open role now' : 'Best role: ${best.$1.title}', top),
    Reason('growth', c.growth >= 0 ? 'Team grew ${c.growth}% this year' : 'Team shrank ${-c.growth}% this year', grow),
  ]);
}
