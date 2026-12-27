import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  var _step = 0;
  var _goal = const Goal(skills: {'Flutter', 'Dart'});
  var _sample = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pickDept(Dept d) => setState(() => _goal = _goal.copyWith(dept: d, skills: d == Dept.engineering ? const {'Flutter', 'Dart'} : const {}));

  @override
  Widget build(BuildContext context) {
    final c = context.jf, ws = context.read<Workspace>();
    // Skills that belong to the chosen field, taken from its jobs.
    final skills = {for (final j in ws.directory.jobs) if (j.dept == _goal.dept) ...j.skills}.toList()..sort();
    final page = switch (_step) {
      0 => _Intro(onNext: () => setState(() => _step = 1)),
      1 => _Card(
          title: 'What are you looking for?',
          text: 'This sets your match scores. You can change it later.',
          action: 'Continue',
          onNext: () => setState(() => _step = 2),
          children: [
            TextField(controller: _name, textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name], decoration: const InputDecoration(labelText: 'Your name')),
            const SizedBox(height: 18),
            Text('Field', style: context.type.titleMedium),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final d in Dept.values) if (d != Dept.talent) Pick(d.label, on: _goal.dept == d, onTap: () => _pickDept(d))]),
            const SizedBox(height: 18),
            Text('Level', style: context.type.titleMedium),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final l in JobLevel.values) Pick(l.label, on: _goal.level == l, onTap: () => setState(() => _goal = _goal.copyWith(level: l)))]),
            const SizedBox(height: 18),
            Text('Your skills', style: context.type.titleMedium),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in skills) Pick(s, on: _goal.skills.contains(s), onTap: () => setState(() => _goal = _goal.copyWith(skills: _goal.skills.contains(s) ? ({..._goal.skills}..remove(s)) : {..._goal.skills, s}))),
            ]),
          ],
        ),
      _ => _Card(
          title: 'How do you want to start?',
          text: 'The directory holds invented people, companies and jobs, so you can try everything safely.',
          action: 'Open JOBFLUX',
          onNext: () => ws.welcome(name: _name.text, goal: _goal, sample: _sample),
          children: [
            for (final (v, t, d) in const [
              (true, 'With example activity', 'A pipeline in motion, two sequences and a full day of tasks. One tap in Settings removes it.'),
              (false, 'With an empty workspace', 'Only the directory. Everything else is yours to add.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  selected: _sample == v,
                  child: Panel(
                    selected: _sample == v, onTap: () => setState(() => _sample = v),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: context.type.titleMedium), const SizedBox(height: 3), Text(d, style: context.type.bodySmall)])),
                      const SizedBox(width: 12),
                      Icon(_sample == v ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: _sample == v ? c.flareText : c.soft),
                    ]),
                  ),
                ),
              ),
          ],
        ),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => _step--);
      },
      child: Scaffold(
        backgroundColor: c.panel,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: context.calm ? 0 : 320),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (w, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(a), child: w)),
                child: KeyedSubtree(key: ValueKey(_step), child: page),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onNext});
  final VoidCallback onNext;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Align(alignment: Alignment.centerLeft, child: Wordmark(color: c.onPanel)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: TweenAnimationBuilder(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: context.calm ? 0 : 1500),
                    curve: Curves.easeInOutCubic,
                    builder: (_, t, __) => CustomPaint(size: Size.square((box.maxHeight * .36).clamp(170, 320)), painter: FluxPainter(line: c.onPanel, accent: c.flare, t: t)),
                  ),
                ),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Your job search, moving.', style: context.type.displaySmall!.copyWith(color: c.onPanel, fontSize: 42)),
                const SizedBox(height: 12),
                Text('Find the right people, write to them on time and follow every application to an answer.', style: context.type.bodyLarge!.copyWith(color: c.panelSoft)),
                const SizedBox(height: 24),
                FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)), onPressed: onNext, child: const Text('Get started')),
                const SizedBox(height: 12),
                Text('No account needed. Your work stays on this device.', textAlign: TextAlign.center, style: context.type.bodySmall!.copyWith(color: c.panelSoft)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.text, required this.action, required this.onNext, required this.children});
  final String title, text, action;
  final VoidCallback onNext;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(14),
        child: Panel(
          padding: EdgeInsets.zero,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(title, style: context.type.headlineMedium),
                  const SizedBox(height: 6),
                  Text(text, style: context.type.bodyMedium!.copyWith(color: context.jf.soft)),
                  const SizedBox(height: 20),
                  ...children,
                ]),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: FilledButton(onPressed: onNext, child: Text(action))),
          ]),
        ),
      );
}
