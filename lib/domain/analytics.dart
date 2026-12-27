import '../core/format.dart';
import 'models.dart';

class DayCount {
  DayCount(this.day);
  final DateTime day;
  int emails = 0, calls = 0, other = 0;
  int get total => emails + calls + other;
}

class SequenceReport {
  const SequenceReport(this.sequence, this.sent, this.replies);
  final Sequence sequence;
  final int sent, replies;
}

/// Numbers for the last [days] days, counted from what was logged.
class Report {
  Report({required this.days, required DateTime now, required List<Activity> history, required List<Mail> mails,
      required List<Application> applications, required List<Sequence> sequences}) {
    final from = addDays(dayOf(now), 1 - days);
    bool inside(DateTime d) => !d.isBefore(from) && !d.isAfter(now);
    perDay = [for (var i = 0; i < days; i++) DayCount(addDays(from, i))];
    for (final h in history) {
      if (!inside(h.at)) continue;
      final d = perDay[daysBetween(from, h.at)];
      switch (h.kind) {
        case Kind.email: d.emails++;
        case Kind.call: d.calls++;
        case Kind.network || Kind.action: d.other++;
        case Kind.interview: interviews++;
        default:
      }
    }
    calls = perDay.fold(0, (a, d) => a + d.calls);
    final sent = mails.where((m) => m.sent && inside(m.at)).toList();
    emails = sent.length;
    replies = sent.where((m) => m.repliedAt != null).length;
    sequencesReport = [
      for (final s in sequences)
        () {
          final own = sent.where((m) => m.sequenceId == s.id);
          return SequenceReport(s, own.length, own.where((m) => m.repliedAt != null).length);
        }(),
    ];
    final started = applications.where((a) => inside(a.moves.first.at)).toList();
    reached = [for (final s in Stage.values) started.where((a) => a.furthest.index >= s.index).length];
    applied = applications.where((a) => a.moves.any((m) => m.stage == Stage.applied && inside(m.at))).length;
  }

  final int days;
  late final List<DayCount> perDay;
  late final int emails, replies, calls, applied;
  int interviews = 0;
  late final List<SequenceReport> sequencesReport;

  /// How many applications started in the period got at least this far.
  late final List<int> reached;

  /// Groups days so a long period still fits on a phone.
  List<DayCount> bars(int most) {
    final size = (perDay.length / most).ceil();
    return [
      for (var i = 0; i < perDay.length; i += size)
        perDay.skip(i).take(size).fold(DayCount(perDay[i].day), (a, d) => a
          ..emails += d.emails
          ..calls += d.calls
          ..other += d.other),
    ];
  }
}
