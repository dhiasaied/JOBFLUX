import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../domain/models.dart';

/// The pipeline as a stream: one line per application. Each line runs along
/// the top and turns down at the stage the application is in.
class FluxBand extends StatelessWidget {
  const FluxBand({super.key, required this.counts, required this.onStage});

  /// Open applications in each stage.
  final List<int> counts;
  final ValueChanged<Stage> onStage;

  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    final colors = [
      for (var i = 0; i < 6; i++) i == 4 ? c.flare : i == 5 ? onDark(c.good, c.panel) : Color.lerp(c.panelSoft, c.onPanel, i / 3)!,
    ];
    return LayoutBuilder(builder: (context, box) {
      return Stack(children: [
        TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: context.calm ? 0 : 1300),
          curve: Curves.easeInOutCubic,
          builder: (_, t, __) => CustomPaint(size: Size(box.maxWidth, 132), painter: _BandPainter(counts, colors, c.panelLine, t)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 0),
          child: Row(children: [
            for (final s in Stage.values)
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${s.label}: ${counts[s.index]}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onStage(s),
                    borderRadius: BorderRadius.circular(8),
                    child: Column(children: [
                      const SizedBox(height: 138),
                      Text('${counts[s.index]}',
                          style: TextStyle(fontFamily: display, fontWeight: FontWeight.w600, fontSize: 22, height: 1, color: counts[s.index] == 0 ? c.panelSoft : colors[s.index])),
                      const SizedBox(height: 5),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.label, style: context.type.labelSmall!.copyWith(color: c.panelSoft)))),
                      const SizedBox(height: 4),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]);
    });
  }
}

Color onDark(Color c, Color on) => c.computeLuminance() > on.computeLuminance() + .18 ? c : Color.lerp(c, Colors.white, .5)!;

class _BandPainter extends CustomPainter {
  const _BandPainter(this.counts, this.colors, this.rail, this.t);
  final List<int> counts;
  final List<Color> colors;
  final Color rail;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = counts.fold(0, (a, b) => a + b);
    final col = size.width / counts.length;
    if (n == 0) {
      final p = Paint()
        ..color = rail
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, 40), Offset(size.width, 40), p);
      return;
    }
    final widest = counts.reduce((a, b) => a > b ? a : b);
    var gap = 9.0;
    if (gap * n > 78) gap = 78 / n;
    if (gap * widest > col - 14) gap = (col - 14) / widest;
    final w = (gap * .56).clamp(1.2, 5.0);
    var line = 0; // counted from the bottom of the stream
    for (var s = 0; s < counts.length; s++) {
      for (var k = 0; k < counts[s]; k++) {
        final y = 6 + (n - 1 - line) * gap;
        final x = col * (s + .5) + (k - (counts[s] - 1) / 2) * gap;
        final r = 12 + k * gap, end = size.height - 6;
        final path = Path()
          ..moveTo(0, y)
          ..lineTo(x - r, y)
          ..arcToPoint(Offset(x, y + r), radius: Radius.circular(r))
          ..lineTo(x, end);
        final m = path.computeMetrics().first;
        final paint = Paint()
          ..color = colors[s]
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w;
        // Lines set off one after another.
        final own = ((t * 1.35) - .35 * line / n).clamp(0.0, 1.0);
        canvas.drawPath(m.extractPath(0, m.length * own), paint);
        if (own == 1) canvas.drawCircle(Offset(x, end), w * .95, Paint()..color = colors[s]);
        line++;
      }
    }
  }

  @override
  bool shouldRepaint(_BandPainter o) => o.t != t || o.counts.toString() != counts.toString() || o.colors.toString() != colors.toString();
}
