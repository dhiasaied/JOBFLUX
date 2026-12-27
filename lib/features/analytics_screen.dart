import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/analytics.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'shell.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  var _days = 30;
  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf;
    final r = Report(days: _days, now: ws.now(), history: ws.history, mails: ws.mails, applications: ws.applications, sequences: ws.sequences);
    final busy = r.sequencesReport.where((s) => s.sent > 0).toList();
    return Scaffold(
      appBar: pageBar(context, title: const Text('Analytics')),
      body: PageBody(children: [
        Segments(items: const {7: '7 days', 30: '30 days', 90: '90 days'}, value: _days, onChanged: (v) => setState(() => _days = v)),
        const SizedBox(height: 14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(percent(r.replies, r.emails), style: context.type.displaySmall!.copyWith(fontSize: 46)),
            const SizedBox(height: 4),
            Text(r.emails == 0 ? 'No email sent in this period.' : '${count(r.replies, 'reply', 'replies')} to ${count(r.emails, 'email')} sent', style: context.type.bodyMedium!.copyWith(color: c.soft)),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 14),
            Row(children: [
              for (final (n, l) in [(r.applied, 'Applied'), (r.calls, 'Calls'), (r.interviews, 'Interviews')])
                Expanded(child: MergeSemantics(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('$n', style: context.type.headlineSmall), Text(l, style: context.type.bodySmall)]))),
            ]),
          ]),
        ),
        const SectionTitle('What you did'),
        Panel(child: ActivityChart(r)),
        const SectionTitle('How far applications got'),
        Panel(
          child: r.reached.first == 0
              ? Text('No application started in this period.', style: context.type.bodyMedium)
              : Column(children: [
                  for (final s in Stage.values)
                    MergeSemantics(
                      child: Padding(
                        padding: EdgeInsets.only(top: s.index == 0 ? 0 : 12),
                        child: Row(children: [
                          SizedBox(width: 82, child: Text(s.label, style: context.type.labelMedium)),
                          Expanded(child: Bar(r.reached[s.index] / r.reached.first, color: c.stages[s.index] == c.tint ? c.soft : c.stages[s.index])),
                          SizedBox(width: 84, child: Text('${r.reached[s.index]} · ${percent(r.reached[s.index], r.reached.first)}', textAlign: TextAlign.end, style: context.type.labelMedium)),
                        ]),
                      ),
                    ),
                ]),
        ),
        const SectionTitle('Sequences'),
        if (busy.isEmpty)
          Text('No sequence email was sent in this period.', style: context.type.bodySmall)
        else
          RowGroup(children: [
            for (final s in busy)
              Line(
                  title: s.sequence.name, sub: '${count(s.sent, 'email')}, ${count(s.replies, 'reply', 'replies')}',
                  end: Text(percent(s.replies, s.sent), style: context.type.headlineSmall), onTap: () => context.push('/sequence/${s.sequence.id}')),
          ]),
        const SizedBox(height: 14),
        Text('Counted from what you logged in JOBFLUX. Opens are not tracked.', style: context.type.bodySmall),
      ]),
    );
  }
}
