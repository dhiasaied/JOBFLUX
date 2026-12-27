import 'models.dart';
import 'search.dart';

/// What a typed request asks for. Worked out from words, with no model.
sealed class Ask {
  const Ask();
}

class AskSearch extends Ask {
  const AskSearch(this.kind, this.query, this.read);
  final SearchKind kind;
  final Query query;

  /// The words that were understood, shown back to the person.
  final List<String> read;
}

class AskToday extends Ask {
  const AskToday();
}

class AskPipeline extends Ask {
  const AskPipeline();
}

class AskMail extends Ask {
  const AskMail(this.personId);
  final String personId;
}

class AskTask extends Ask {
  const AskTask(this.title, this.days);
  final String title;
  final int days;
}

class AskUnknown extends Ask {
  const AskUnknown();
}

Ask understand(String input, {required Iterable<Person> people, required List<String> cities, required List<String> industries, required List<String> skills}) {
  final s = ' ${input.toLowerCase().replaceAll(RegExp(r"[^\w\s+#./'-]", unicode: true), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';
  bool has(String words) => RegExp('(?<![a-z0-9])(?:$words)(?![a-z0-9])').hasMatch(s);
  if (s.trim().isEmpty) return const AskUnknown();

  final remind = RegExp(r'^\s*(?:remind me to|add a task to|add a to-do to|add task|todo:?)\s+(.+)$', caseSensitive: false).firstMatch(input.trim());
  if (remind != null) {
    var title = remind.group(1)!.trim();
    var days = 0;
    final when = RegExp(r'\s+(today|tomorrow|next week|in (\d+) days?)\.?$', caseSensitive: false).firstMatch(title);
    if (when != null) {
      final w = when.group(1)!.toLowerCase();
      days = when.group(2) != null ? int.parse(when.group(2)!).clamp(0, 365) : w == 'tomorrow' ? 1 : w == 'next week' ? 7 : 0;
      title = title.substring(0, when.start);
    }
    return AskTask(title[0].toUpperCase() + title.substring(1), days);
  }

  if (has('email|write|draft|message|mail')) {
    final hit = people.where((p) => has(RegExp.escape(p.name.toLowerCase()))).firstOrNull ??
        people.where((p) => has(RegExp.escape(p.first.toLowerCase()))).firstOrNull;
    if (hit != null) return AskMail(hit.id);
  }

  final read = <String>[];
  final depts = <Dept>{}, ranks = <Rank>{}, levels = <JobLevel>{}, modes = <WorkMode>{};
  void match<T>(Set<T> to, T v, String words, String label) {
    if (has(words)) {
      to.add(v);
      read.add(label);
    }
  }

  final wantsPeople = has('people|person|contacts?|recruiters?|managers?|who|hiring managers?|directors?|leads?|founders?|cto|vps?');
  final wantsCompanies = has('compan(?:y|ies)|employers?|startups?|firms?');
  final wantsJobs = has('jobs?|roles?|openings?|positions?|vacanc(?:y|ies)');
  match(depts, Dept.talent, 'recruiters?|talent|hr', 'talent');
  match(depts, Dept.engineering, 'engineers?|engineering|developers?|dev', 'engineering');
  match(depts, Dept.design, 'designers?|design|ux|ui', 'design');
  match(depts, Dept.product, 'product (?:managers?|owners?|roles?|jobs?|people)|product', 'product');
  match(depts, Dept.data, 'data|analysts?|analytics', 'data');
  match(depts, Dept.marketing, 'marketing|marketers?|growth', 'marketing');
  if (depts.contains(Dept.design) && has('product designers?')) {
    depts.remove(Dept.product);
    read.remove('product');
  }
  match(modes, WorkMode.remote, 'remote', 'remote');
  match(modes, WorkMode.hybrid, 'hybrid', 'hybrid');
  match(modes, WorkMode.office, 'on-site|onsite|office', 'on-site');
  match(levels, JobLevel.junior, 'junior|graduate|entry', 'junior');
  match(levels, JobLevel.senior, 'senior', 'senior');
  final cityHits = {for (final c in cities) if (has(RegExp.escape(c.toLowerCase()))) c};
  final industryHits = {for (final c in industries) if (c != 'Design' && has(RegExp.escape(c.toLowerCase()))) c};
  final skillHits = [for (final k in skills) if (k != 'Research' && k != 'Writing' && k != 'Analytics' && has(RegExp.escape(k.toLowerCase()))) k];
  read
    ..addAll(cityHits)
    ..addAll(industryHits)
    ..addAll(skillHits);
  final pay = RegExp(r'(?:over|above|from|least|min(?:imum)?)\s*€?\s*(\d{2,3})\s*k?').firstMatch(s);
  final minPay = pay == null ? 0 : int.parse(pay.group(1)!);
  if (minPay > 0) read.add('from €${minPay}k');
  final hiring = has('hiring');
  final good = has('best|good|top|strong');
  if (good) read.add('good match or better');

  final looks = read.isNotEmpty || wantsPeople || wantsCompanies || wantsJobs;
  if (!looks || (read.isEmpty && has('my|pipeline'))) {
    if (has("today|now|next|start|first|plan|due")) return const AskToday();
    if (has('pipeline|applications?|offers?|progress|doing|stand')) return const AskPipeline();
  }
  if (!looks) return const AskUnknown();

  final kind = wantsCompanies ? SearchKind.companies : wantsJobs || (!wantsPeople && (skillHits.isNotEmpty || modes.isNotEmpty || levels.isNotEmpty || minPay > 0)) ? SearchKind.jobs : wantsPeople ? SearchKind.people : SearchKind.jobs;
  if (kind == SearchKind.people) {
    match(ranks, Rank.director, 'directors?|heads? of', 'director');
    match(ranks, Rank.manager, '(?<!hiring )managers?', 'manager');
    match(ranks, Rank.lead, 'leads?', 'lead');
    match(ranks, Rank.chief, 'founders?|cto|ceo|chiefs?', 'C-level');
    match(ranks, Rank.vp, 'vps?', 'VP');
  }
  return AskSearch(
    kind,
    Query(
      // A person has no skills, so skills only narrow jobs and companies.
      text: kind == SearchKind.people ? '' : skillHits.join(' '),
      depts: depts, ranks: ranks, levels: kind == SearchKind.jobs ? levels : const {}, modes: kind == SearchKind.jobs ? modes : const {}, cities: cityHits,
      industries: industryHits, minPay: kind == SearchKind.jobs ? minPay : 0, hiring: hiring && kind != SearchKind.jobs, minScore: good ? 60 : 0,
    ),
    read,
  );
}
