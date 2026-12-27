import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobflux/core/format.dart';
import 'package:jobflux/core/palette.dart';
import 'package:jobflux/core/theme.dart';
import 'package:jobflux/data/directory.dart';
import 'package:jobflux/domain/assistant.dart';
import 'package:jobflux/domain/csv.dart';
import 'package:jobflux/domain/models.dart';
import 'package:jobflux/domain/scoring.dart';
import 'package:jobflux/domain/search.dart';
import 'package:jobflux/domain/writer.dart';

void main() {
  final d = Directory.sample;
  Ask ask(String s) => understand(s, people: d.people, cities: d.cities, industries: d.industries, skills: d.skills);

  group('directory', () {
    test('ids are unique and every link resolves', () {
      final companies = {for (final c in d.companies) c.id};
      expect({for (final p in d.people) p.email}.length, d.people.length);
      expect({for (final p in d.people) p.phone}.length, d.people.length);
      for (final p in d.people) {
        expect(companies, contains(p.companyId));
        expect(p.email, matches(r'^[a-z.\-]+@[a-z]+\.example$'));
        expect(p.phone, startsWith('+44 7700 900'));
      }
      for (final j in d.jobs) {
        expect(d.people.firstWhere((p) => p.id == j.contactId).companyId, j.companyId);
        expect(j.max, greaterThanOrEqualTo(j.min));
      }
    });
  });

  group('scores', () {
    const g = Goal(skills: {'Flutter', 'Dart'});
    test('a job that fits beats one that does not', () {
      final fit = d.jobs.firstWhere((j) => j.title == 'Flutter Engineer'), other = d.jobs.firstWhere((j) => j.title == 'Marketing Manager');
      expect(scoreJob(fit, g).value, greaterThan(80));
      expect(scoreJob(other, g).value, lessThan(50));
    });
    test('stay between 0 and 100, also with every weight at zero', () {
      final none = g.copyWith(weights: {for (final k in [...jobReasons.keys, ...peopleReasons.keys]) k: 0});
      for (final j in d.jobs) {
        expect(scoreJob(j, g).value, inInclusiveRange(0, 100));
        expect(scoreJob(j, none).value, 0);
      }
    });
    test('a weight of zero removes a reason', () {
      final j = d.jobs.firstWhere((j) => j.title == 'Marketing Manager');
      expect(scoreJob(j, g.copyWith(weights: {'dept': 0})).value, greaterThan(scoreJob(j, g).value));
    });
  });

  group('assistant', () {
    test('reads mode, skill and pay', () {
      final a = ask('Remote Flutter jobs over 45k') as AskSearch;
      expect(a.kind, SearchKind.jobs);
      expect(a.query.modes, {WorkMode.remote});
      expect(a.query.minPay, 45);
      expect(a.query.text, 'Flutter');
    });
    test('reads people by role and city', () {
      final a = ask('Recruiters in Berlin') as AskSearch;
      expect([a.kind, a.query.depts, a.query.cities], [SearchKind.people, {Dept.talent}, {'Berlin'}]);
      final m = ask('engineering managers in Barcelona') as AskSearch;
      expect([m.kind, m.query.depts, m.query.ranks], [SearchKind.people, {Dept.engineering}, {Rank.manager}]);
    });
    test('reads companies by industry', () {
      final a = ask('Healthcare companies hiring in London') as AskSearch;
      expect([a.kind, a.query.industries, a.query.hiring], [SearchKind.companies, {'Healthcare'}, true]);
    });
    test('knows the other requests', () {
      expect(ask('What should I do today?'), isA<AskToday>());
      expect(ask('How is my pipeline?'), isA<AskPipeline>());
      expect(ask('write to Laia'), isA<AskMail>());
      expect(ask('blue bananas'), isA<AskUnknown>());
      expect(ask('   '), isA<AskUnknown>());
      final t = ask('Remind me to update my CV tomorrow') as AskTask;
      expect((t.title, t.days), ('Update my CV', 1));
      expect((ask('Remind me to call Pau in 4 days') as AskTask).days, 4);
    });
  });

  group('csv', () {
    test('writes and reads back quotes, commas and line breaks', () {
      final rows = [['a', 'b,c', 'say "hi"'], ['line\nbreak', '', 'z']];
      expect(readCsv(writeCsv(rows)), rows);
    });
    test('guards against spreadsheet formulas', () => expect(writeCsv([['=1+1']]), "'=1+1"));
    test('reads tabs and semicolons', () {
      expect(readCsv('name\tcity\nAda\tLeeds'), [['name', 'city'], ['Ada', 'Leeds']]);
      expect(readCsv('name;city\nAda;Leeds'), [['name', 'city'], ['Ada', 'Leeds']]);
    });
  });

  group('writer', () {
    test('fills every placeholder and names the gaps', () {
      for (final g in MailGoal.values) {
        for (final t in Tone.values) {
          for (final s in [true, false]) {
            final (sub, body) = draft(goal: g, tone: t, short: s, skills: 'Flutter');
            final full = fill('$sub\n$body', person: d.people.first, company: 'Northpier Health', me: 'Dhia', goal: const Goal());
            expect(full, isNot(contains('{')));
            if (s) expect(gaps(full), isEmpty);
          }
        }
      }
      expect(gaps('one [your question] here'), ['[your question]']);
    });
  });

  group('search', () {
    test('survives storage', () {
      const q = Query(text: 'x', depts: {Dept.data}, levels: {JobLevel.senior}, cities: {'Paris'}, sizes: {1}, minScore: 60, minPay: 50, sort: SortBy.newest);
      expect(Query.fromJson(q.toJson()).toJson(), q.toJson());
      expect(q.active, 6);
    });
  });

  group('dates', () {
    test('count calendar days over a clock change', () {
      expect(daysBetween(DateTime(2026, 3, 28, 23), DateTime(2026, 3, 30, 1)), 2);
      expect(addDays(DateTime(2026, 12, 31, 9), 1), DateTime(2027, 1, 1, 9));
      expect(relativeDay(DateTime(2026, 9, 14), DateTime(2026, 9, 15)), 'Yesterday');
    });
  });

  group('colours', () {
    final odd = [
      ...Palette.presets,
      const Palette('white', ink: Colors.white, flare: Colors.white, mist: Colors.white),
      const Palette('black', ink: Colors.black, flare: Colors.black, mist: Colors.black),
      const Palette('loud', ink: Color(0xFFFF00FF), flare: Color(0xFF00FF00), mist: Color(0xFFFF0000)),
      const Palette('grey', ink: Color(0xFF808080), flare: Color(0xFF808080), mist: Color(0xFF808080)),
    ];
    for (final p in odd) {
      for (final b in Brightness.values) {
        test('${p.name} stays readable in ${b.name}', () {
          final c = JfColors.from(p, b);
          for (final (n, fg, bg) in [
            ('text/bg', c.text, c.bg), ('text/surface', c.text, c.surface), ('text/sunken', c.text, c.sunken), ('soft/bg', c.soft, c.bg), ('soft/surface', c.soft, c.surface),
            ('soft/sunken', c.soft, c.sunken), ('onPanel', c.onPanel, c.panel), ('panelSoft', c.panelSoft, c.panel), ('onFlare', c.onFlare, c.flare), ('flareText', c.flareText, c.surface),
            ('text/tint', c.text, c.tint), ('text/flareTint', c.text, c.flareTint), ('good', c.good, c.goodTint), ('warn', c.warn, c.warnTint), ('bad', c.bad, c.badTint),
          ]) {
            expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$n is ${contrast(fg, bg).toStringAsFixed(2)}');
          }
        });
      }
    }
    test('hex codes', () {
      expect(hexOf(parseHex('#fF7a4D')!), 'FF7A4D');
      expect(hexOf(parseHex('abc')!), 'AABBCC');
      expect(parseHex('12345'), isNull);
    });
  });
}
