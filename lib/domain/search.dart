import 'models.dart';

enum SortBy {
  score('Best match'), name('Name'), newest('Newest');
  const SortBy(this.label);
  final String label;
}

/// The filters of the search page. The same object is kept in a saved search.
class Query {
  const Query({this.text = '', this.depts = const {}, this.ranks = const {}, this.levels = const {}, this.modes = const {},
      this.cities = const {}, this.industries = const {}, this.sizes = const {}, this.minScore = 0, this.minPay = 0,
      this.hiring = false, this.savedOnly = false, this.sort = SortBy.score});
  final String text;
  final Set<Dept> depts;
  final Set<Rank> ranks;
  final Set<JobLevel> levels;
  final Set<WorkMode> modes;
  final Set<String> cities, industries;

  /// Indexes into [sizeBands].
  final Set<int> sizes;
  final int minScore, minPay;
  final bool hiring, savedOnly;
  final SortBy sort;

  static const sizeBands = [(1, 50), (51, 200), (201, 1000), (1001, 1000000)];
  static String sizeLabel(int i) => const ['1–50', '51–200', '201–1,000', '1,000+'][i];

  int get active => depts.length + ranks.length + levels.length + modes.length + cities.length + industries.length + sizes.length +
      (minScore > 0 ? 1 : 0) + (minPay > 0 ? 1 : 0) + (hiring ? 1 : 0) + (savedOnly ? 1 : 0);

  Query copyWith({String? text, Set<Dept>? depts, Set<Rank>? ranks, Set<JobLevel>? levels, Set<WorkMode>? modes, Set<String>? cities,
          Set<String>? industries, Set<int>? sizes, int? minScore, int? minPay, bool? hiring, bool? savedOnly, SortBy? sort}) =>
      Query(text: text ?? this.text, depts: depts ?? this.depts, ranks: ranks ?? this.ranks, levels: levels ?? this.levels,
          modes: modes ?? this.modes, cities: cities ?? this.cities, industries: industries ?? this.industries, sizes: sizes ?? this.sizes,
          minScore: minScore ?? this.minScore, minPay: minPay ?? this.minPay, hiring: hiring ?? this.hiring,
          savedOnly: savedOnly ?? this.savedOnly, sort: sort ?? this.sort);

  bool _words(String hay) {
    final h = hay.toLowerCase();
    return text.toLowerCase().split(RegExp(r'\s+')).every((w) => w.isEmpty || h.contains(w));
  }

  bool _in<T>(Set<T> s, T v) => s.isEmpty || s.contains(v);
  bool _size(int n) => sizes.isEmpty || sizes.any((i) => n >= sizeBands[i].$1 && n <= sizeBands[i].$2);

  bool person(Person p, Company? c, {required int score, required bool saved, required bool isHiring}) =>
      _words('${p.name} ${p.title} ${c?.name ?? p.companyId} ${p.city}') && _in(depts, p.dept) && _in(ranks, p.rank) && _in(cities, p.city) &&
      (industries.isEmpty || industries.contains(c?.industry)) && (sizes.isEmpty || _size(c?.size ?? 0)) && score >= minScore &&
      (!hiring || isHiring) && (!savedOnly || saved);

  bool company(Company c, {required int score, required bool saved, required List<Job> jobs}) =>
      _words('${c.name} ${c.industry} ${c.city} ${c.stack.join(' ')}') && _in(cities, c.city) && _in(industries, c.industry) && _size(c.size) &&
      (depts.isEmpty || jobs.any((j) => depts.contains(j.dept))) && score >= minScore && (!hiring || jobs.isNotEmpty) && (!savedOnly || saved);

  bool job(Job j, Company c, {required int score, required bool saved}) =>
      _words('${j.title} ${c.name} ${j.city} ${j.skills.join(' ')}') && _in(depts, j.dept) && _in(levels, j.level) && _in(modes, j.mode) &&
      _in(cities, j.city) && _in(industries, c.industry) && _size(c.size) && j.max >= minPay && score >= minScore && (!savedOnly || saved);

  Map<String, dynamic> toJson() => {
        'text': text, 'depts': [for (final e in depts) e.name], 'ranks': [for (final e in ranks) e.name], 'levels': [for (final e in levels) e.name],
        'modes': [for (final e in modes) e.name], 'cities': [...cities], 'industries': [...industries], 'sizes': [...sizes], 'score': minScore,
        'pay': minPay, 'hiring': hiring, 'saved': savedOnly, 'sort': sort.name,
      };
  factory Query.fromJson(Map<String, dynamic> j) {
    Set<T> e<T extends Enum>(List<T> all, String k) => {for (final v in all) if ((j[k] as List? ?? const []).contains(v.name)) v};
    return Query(
      text: j['text'] as String? ?? '', depts: e(Dept.values, 'depts'), ranks: e(Rank.values, 'ranks'), levels: e(JobLevel.values, 'levels'),
      modes: e(WorkMode.values, 'modes'), cities: {...(j['cities'] as List? ?? const []).cast<String>()},
      industries: {...(j['industries'] as List? ?? const []).cast<String>()}, sizes: {...(j['sizes'] as List? ?? const []).cast<int>()},
      minScore: j['score'] as int? ?? 0, minPay: j['pay'] as int? ?? 0, hiring: j['hiring'] == true, savedOnly: j['saved'] == true,
      sort: SortBy.values.asNameMap()[j['sort']] ?? SortBy.score,
    );
  }
}

class SavedSearch {
  const SavedSearch(this.name, this.kind, this.query);
  final String name;
  final SearchKind kind;
  final Query query;
  Map<String, dynamic> toJson() => {'name': name, 'kind': kind.name, 'q': query.toJson()};
  factory SavedSearch.fromJson(Map<String, dynamic> j) => SavedSearch(
      j['name'] as String, SearchKind.values.asNameMap()[j['kind']] ?? SearchKind.people, Query.fromJson((j['q'] as Map).cast<String, dynamic>()));
}
