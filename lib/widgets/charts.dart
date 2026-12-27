import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/analytics.dart';

/// Stacked bars per day. Tap or drag across to read a day.
class ActivityChart extends StatefulWidget {
  const ActivityChart(this.report, {super.key});
  final Report report;
  @override
  State<ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<ActivityChart> {
  int? _at;

  @override
  void didUpdateWidget(ActivityChart old) {
    super.didUpdateWidget(old);
    if (old.report.days != widget.report.days) _at = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.jf, bars = widget.report.bars(15);
    final colors = [c.panel == c.surface ? c.text : Color.lerp(c.text, c.surface, .12)!, c.flare, Color.lerp(c.tint, c.text, .28)!];
    final most = bars.fold(0, (a, b) => b.total > a ? b.total : a);
    final top = most <= 4 ? 4 : (most / 4).ceil() * 4;
    final d = _at == null ? null : bars[_at!];
    final size = (widget.report.days / 15).ceil();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 22,
        child: Text(
          d == null
              ? 'Tap a bar to read it'
              : '${size > 1 ? '${shortDate(d.day)} – ${shortDate(addDays(d.day, size - 1))}' : longDate(d.day)}: ${count(d.emails, 'email')}, ${count(d.calls, 'call')}, ${d.other} other',
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: d == null ? context.type.bodySmall : context.type.labelMedium,
        ),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, box) {
        void pick(Offset p) => setState(() => _at = ((p.dx - 26) / ((box.maxWidth - 26) / bars.length)).floor().clamp(0, bars.length - 1));
        return Semantics(
          label: 'Activity chart. ${bars.fold(0, (a, b) => a + b.total)} actions in ${widget.report.days} days.',
          child: GestureDetector(
            onTapDown: (e) => pick(e.localPosition),
            onHorizontalDragUpdate: (e) => pick(e.localPosition),
            child: TweenAnimationBuilder(
              key: ValueKey(widget.report.days),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: context.calm ? 0 : 600),
              curve: Curves.easeOutCubic,
              builder: (_, t, __) => CustomPaint(size: Size(box.maxWidth, 172), painter: _ChartPainter(bars, colors, c, top, t, _at, context.type.labelSmall!)),
            ),
          ),
        );
      }),
      const SizedBox(height: 10),
      Wrap(spacing: 16, runSpacing: 6, children: [
        for (final (i, l) in const ['Emails', 'Calls', 'LinkedIn and to-dos'].indexed)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 11, height: 11, decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(l, style: context.type.labelSmall),
          ]),
      ]),
    ]);
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.bars, this.colors, this.c, this.top, this.t, this.at, this.style);
  final List<DayCount> bars;
  final List<Color> colors;
  final JfColors c;
  final int top;
  final double t;
  final int? at;
  final TextStyle style;

  void _text(Canvas canvas, String s, Offset o, {bool center = false}) {
    final p = TextPainter(text: TextSpan(text: s, style: style.copyWith(fontSize: 11)), textDirection: TextDirection.ltr)..layout();
    p.paint(canvas, Offset(center ? o.dx - p.width / 2 : o.dx, o.dy));
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 26.0, low = 20.0;
    final h = size.height - low - 6, w = (size.width - left) / bars.length;
    for (var i = 0; i <= 4; i++) {
      final y = 6 + h - h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), Paint()..color = c.line);
      if (i.isEven) _text(canvas, '${top * i ~/ 4}', Offset(0, y - 8));
    }
    final every = (bars.length / 5).ceil();
    for (final (i, b) in bars.indexed) {
      final x = left + w * i, bw = (w - 3).clamp(3.0, 26.0), bx = x + (w - bw) / 2;
      if (at == i) canvas.drawRect(Rect.fromLTWH(x, 6, w, h), Paint()..color = c.sunken);
      var y = 6 + h;
      final parts = [b.emails, b.calls, b.other];
      final last = parts.lastIndexWhere((v) => v > 0);
      for (final (k, v) in parts.indexed) {
        if (v == 0) continue;
        final bh = h * v / top * t;
        final r = Radius.circular(k == last ? 3 : 0);
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(bx, y - bh + (k == last ? 0 : 1.5), bx + bw, y), topLeft: r, topRight: r), Paint()..color = colors[k]);
        y -= bh;
      }
      if (i % every == 0) _text(canvas, shortDate(b.day), Offset((x + w / 2).clamp(left + 14, size.width - 16), size.height - 15), center: true);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter o) => true;
}
