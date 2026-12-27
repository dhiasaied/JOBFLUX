import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../domain/scoring.dart';
import '../state/workspace.dart';

/// Keeps page content at a readable width and adds the side margins.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.width = 760, this.controller, this.bottom = 32, this.top = 4});
  final List<Widget> children;
  final double width, bottom, top;
  final ScrollController? controller;

  static double side(BuildContext c, double box, double width) => ((box - width) / 2).clamp(c.wide ? 28.0 : 18.0, 2000.0);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(side(context, box.maxWidth, width), top, side(context, box.maxWidth, width), bottom + MediaQuery.paddingOf(context).bottom),
          children: children,
        ),
      );
}

/// A white card with a hairline border.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color, this.border, this.selected = false});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color, border;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    return Material(
      color: color ?? c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? c.text : border ?? c.line, width: selected ? 1.6 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Rows inside one card, split by hairlines.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Panel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (final (i, w) in children.indexed) ...[if (i > 0) const Divider(), w],
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction, this.top = 28});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: onAction == null ? 10 : 2),
        child: Row(children: [
          Expanded(child: Semantics(header: true, child: Text(text, style: context.type.titleLarge))),
          if (onAction != null)
            TextButton(onPressed: onAction, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)), child: Text(action!)),
        ]),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.person, {super.key, this.size = 42});
  final Person person;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final fill = [c.tint, c.flareTint, c.panel, c.goodTint, c.sunken][person.name.codeUnits.fold(0, (a, b) => a + b) % 5];
    return ExcludeSemantics(
      child: Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle, border: fill == c.sunken ? Border.all(color: c.line) : null),
        child: Text(initials(person.name),
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontFamily: display, fontWeight: FontWeight.w600, fontSize: size * .36, height: 1, color: fill == c.panel ? c.onPanel : c.text)),
      ),
    );
  }
}

/// A company sign drawn from its name: one of eight simple shapes.
class CompanyMark extends StatelessWidget {
  const CompanyMark(this.name, {super.key, this.size = 42});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, n = name.codeUnits.fold(8, (a, b) => (a * 5 + b) & 0xFFFF);
    final (Color bg, Color fg) = [(c.panel, c.flare), (c.tint, c.text), (c.flareTint, c.flareText), (c.panel, c.onPanel)][n % 4];
    return ExcludeSemantics(
      child: SizedBox.square(dimension: size, child: CustomPaint(painter: _MarkPainter((n ~/ 4) % 8, bg, fg))),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.shape, this.bg, this.fg);
  final int shape;
  final Color bg, fg;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * .24)), Paint()..color = bg);
    canvas.translate(s.width * .24, s.width * .24);
    final u = s.width * .52, p = Paint()..color = fg;
    final line = Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .2
      ..strokeCap = StrokeCap.round;
    switch (shape) {
      case 0:
        canvas.drawCircle(Offset(u * .3, u * .5), u * .3, p);
        canvas.drawCircle(Offset(u * .8, u * .5), u * .2, p);
      case 1:
        canvas.drawRect(Rect.fromLTWH(0, 0, u * .45, u), p);
        canvas.drawRect(Rect.fromLTWH(u * .55, u * .5, u * .45, u * .5), p);
      case 2:
        canvas.drawPath(Path()..moveTo(u / 2, 0)..lineTo(u, u)..lineTo(0, u)..close(), p);
      case 3:
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(Offset(u * .1, u * (.15 + i * .35)), Offset(u * (1 - i * .25), u * (.15 + i * .35)), line);
        }
      case 4:
        canvas.drawArc(Rect.fromLTWH(u * .1, u * .1, u * .8, u * .8), .6, 5, false, line);
      case 5:
        canvas.drawPath(Path()..moveTo(u / 2, 0)..lineTo(u, u / 2)..lineTo(u / 2, u)..lineTo(0, u / 2)..close(), p);
      case 6:
        canvas.drawArc(Rect.fromLTWH(0, 0, u, u), 3.14159, 3.14159, true, p);
        canvas.drawRect(Rect.fromLTWH(0, u * .62, u, u * .22), p);
      default:
        canvas.drawPath(Path()..moveTo(0, u * .8)..quadraticBezierTo(u * .25, -u * .1, u * .5, u * .5)..quadraticBezierTo(u * .75, u * 1.1, u, u * .2), line);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.shape != shape || o.bg != bg || o.fg != fg;
}

/// The match score, as a number with an optional word.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge(this.score, {super.key, this.word = false});
  final Score score;
  final bool word;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final (Color bg, Color fg) = switch (score.value) { >= 80 => (c.good, c.on(c.good)), >= 60 => (c.goodTint, c.good), >= 40 => (c.warnTint, c.warn), _ => (c.sunken, c.soft) };
    final n = Container(
      constraints: const BoxConstraints(minWidth: 32),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      alignment: word ? null : Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text('${score.value}', maxLines: 1, softWrap: false, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), textAlign: TextAlign.center, style: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1, color: fg)),
    );
    return Semantics(
      label: 'Match ${score.value} of 100, ${score.label}',
      excludeSemantics: true,
      child: word
          ? Row(mainAxisSize: MainAxisSize.min, children: [n, const SizedBox(width: 8), Flexible(child: Text('${score.label} match', style: context.type.labelMedium))])
          : SizedBox(width: 42, child: n),
    );
  }
}

/// Why a score is what it is: one bar per reason.
class ScoreReasons extends StatelessWidget {
  const ScoreReasons(this.score, {super.key});
  final Score score;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final r in score.reasons)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              Expanded(child: Text(r.text, style: context.type.bodyMedium)),
              const SizedBox(width: 12),
              Semantics(label: '${(r.share * 100).round()} percent', child: Bar(r.share, width: 84)),
            ]),
          ),
      ]);
}

class Bar extends StatelessWidget {
  const Bar(this.share, {super.key, this.width, this.color});
  final double share;
  final double? width;
  final Color? color;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width, height: 6,
        child: TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: share.clamp(0.0, 1.0)),
          duration: Duration(milliseconds: context.calm ? 0 : 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => CustomPaint(painter: _BarPainter(v, color ?? context.jf.flare, context.jf.tint)),
        ),
      );
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.v, this.fg, this.bg);
  final double v;
  final Color fg, bg;
  @override
  void paint(Canvas canvas, Size s) {
    final r = Radius.circular(s.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, r), Paint()..color = bg);
    if (v > 0) canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s.width * v < s.height ? s.height : s.width * v, s.height), r), Paint()..color = fg);
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.v != v || o.fg != fg || o.bg != bg;
}

/// A small label with a soft fill.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.fill, this.icon});
  final String text;
  final Color? color, fill;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: fill ?? context.jf.sunken, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color ?? context.jf.text), const SizedBox(width: 4)],
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.labelMedium!.copyWith(fontSize: 12.5, height: 1.25, color: color))),
        ]),
      );
}

/// A choice that can be on or off. Used for filters and options.
class Pick extends StatelessWidget {
  const Pick(this.label, {super.key, required this.on, required this.onTap, this.icon, this.onRemove});
  final String label;
  final bool on;
  final VoidCallback? onTap, onRemove;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.jf, fg = on ? c.surface : c.text;
    return Semantics(
      button: true, selected: on,
      child: Material(
        color: on ? c.text : c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: on ? c.text : c.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: EdgeInsets.only(left: 12, right: onRemove == null ? 12 : 2, top: 6, bottom: 6),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 6)],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: context.type.labelMedium!.copyWith(color: fg))),
                if (onRemove != null)
                  InkResponse(onTap: onRemove, radius: 18, child: Padding(padding: const EdgeInsets.all(8), child: Icon(Icons.close_rounded, size: 16, color: fg, semanticLabel: 'Remove $label'))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two to four views of the same page.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.items, required this.value, required this.onChanged});
  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final at = items.keys.toList().indexOf(value);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.tint, borderRadius: BorderRadius.circular(12)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            alignment: Alignment(items.length == 1 ? 0 : at / (items.length - 1) * 2 - 1, 0),
            duration: Duration(milliseconds: context.calm ? 0 : 240),
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
                widthFactor: 1 / items.length, heightFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: c.text, borderRadius: BorderRadius.circular(9)))),
          ),
        ),
        Row(children: [
          for (final e in items.entries)
            Expanded(
              child: Semantics(
                button: true, selected: e.key == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(e.key),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 42),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.labelLarge!.copyWith(color: e.key == value ? c.surface : c.text)),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// What a page shows before it has anything to show.
class Empty extends StatelessWidget {
  const Empty(this.title, this.text, {super.key, this.action, this.onAction, this.icon = Icons.waves_rounded});
  final String title, text;
  final String? action;
  final VoidCallback? onAction;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 30, color: context.jf.flareText),
          const SizedBox(height: 12),
          Text(title, style: context.type.headlineSmall),
          const SizedBox(height: 6),
          Text(text, style: context.type.bodyMedium!.copyWith(color: context.jf.soft)),
          if (onAction != null) ...[const SizedBox(height: 16), FilledButton(onPressed: onAction, child: Text(action!))],
        ]),
      );
}

IconData channelIcon(Channel c) => switch (c) {
      Channel.email => Icons.mail_outline_rounded,
      Channel.call => Icons.call_outlined,
      Channel.network => Icons.person_add_alt_rounded,
      Channel.action => Icons.check_box_outlined,
    };
IconData kindIcon(Kind k) => switch (k) {
      Kind.note => Icons.sticky_note_2_outlined,
      Kind.email => Icons.mail_outline_rounded,
      Kind.reply => Icons.reply_rounded,
      Kind.call => Icons.call_outlined,
      Kind.network => Icons.person_add_alt_rounded,
      Kind.stage => Icons.moving_rounded,
      Kind.interview => Icons.event_outlined,
      Kind.saved => Icons.bookmark_outline_rounded,
      Kind.action => Icons.check_rounded,
    };

/// History, newest first.
class Timeline extends StatelessWidget {
  const Timeline(this.items, {super.key, this.most = 50});
  final List<Activity> items;
  final int most;
  @override
  Widget build(BuildContext context) {
    final now = context.read<Workspace>().now();
    if (items.isEmpty) return Text('Nothing here yet. Emails, calls and notes will show up in order.', style: context.type.bodySmall);
    return RowGroup(children: [
      for (final a in items.take(most))
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(kindIcon(a.kind), size: 19, color: a.kind == Kind.reply ? context.jf.good : context.jf.soft),
            const SizedBox(width: 12),
            Expanded(child: Text(a.text, style: context.type.bodyMedium)),
            const SizedBox(width: 12),
            Text(relativeDay(a.at, now), style: context.type.labelSmall),
          ]),
        ),
    ]);
  }
}

/// A short message at the bottom, with undo when the last change allows it.
void say(BuildContext context, String text, {bool undo = false}) {
  final ws = context.read<Workspace>();
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(text),
      width: MediaQuery.sizeOf(context).width > 600 ? 460 : null,
      duration: const Duration(seconds: 4),
      action: undo ? SnackBarAction(label: 'Undo', onPressed: ws.undo) : null,
    ));
}

Future<void> copyText(BuildContext context, String text, String what) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) say(context, '$what copied');
}

/// A bottom sheet with a title that keeps clear of the keyboard.
Future<T?> openSheet<T>(BuildContext context, String title, WidgetBuilder body) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: context.type.headlineSmall),
            const SizedBox(height: 14),
            Builder(builder: body),
          ]),
        ),
      ),
    );

/// Asks for one line of text. Returns null when cancelled or empty.
Future<String?> askText(BuildContext context, String title, {String initial = '', String hint = '', String action = 'Save', int lines = 1}) =>
    openSheet<String>(context, title, (_) => _AskText(initial, hint, action, lines));

class _AskText extends StatefulWidget {
  const _AskText(this.initial, this.hint, this.action, this.lines);
  final String initial, hint, action;
  final int lines;
  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final _c = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _done() {
    if (_c.text.trim().isNotEmpty) Navigator.pop(context, _c.text.trim());
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
            controller: _c, autofocus: true, minLines: widget.lines, maxLines: widget.lines == 1 ? 1 : 8,
            textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: widget.hint), onSubmitted: widget.lines == 1 ? (_) => _done() : null),
        const SizedBox(height: 14),
        ListenableBuilder(listenable: _c, builder: (_, __) => FilledButton(onPressed: _c.text.trim().isEmpty ? null : _done, child: Text(widget.action))),
      ]);
}

Future<bool> confirm(BuildContext context, String title, String text, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(title: Text(title), content: Text(text), actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
      ]),
    ) ??
    false;

/// One line with an icon or mark, two texts and something at the end.
class Line extends StatelessWidget {
  const Line({super.key, this.lead, required this.title, this.sub, this.end, this.onTap, this.strike = false});
  final Widget? lead, end;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final bool strike;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            if (lead != null) ...[lead!, const SizedBox(width: 12)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: context.type.titleMedium!.copyWith(height: 1.25, decoration: strike ? TextDecoration.lineThrough : null, color: strike ? context.jf.soft : null)),
                if (sub != null && sub!.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 3), child: Text(sub!, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.type.bodySmall)),
              ]),
            ),
            if (end != null) ...[const SizedBox(width: 10), end!],
          ]),
        ),
      );
}
