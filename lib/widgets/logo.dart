import 'package:flutter/material.dart';
import '../core/theme.dart';

/// The mark: three lines that travel together and turn into a J. The home
/// page draws every application with the same kind of line.
class FluxMark extends StatelessWidget {
  const FluxMark({super.key, this.size = 28, this.color, this.accent});
  final double size;
  final Color? color, accent;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size), painter: FluxPainter(line: color ?? context.jf.text, accent: accent ?? context.jf.flare));
}

class FluxPainter extends CustomPainter {
  const FluxPainter({required this.line, required this.accent, this.t = 1});
  final Color line, accent;

  /// How much of the mark is drawn, 0 to 1.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 24;
    for (var i = 0; i < 3; i++) {
      final x = (21.5 - i * 5.2) * u, r = (13.6 - i * 5.2) * u, top = (i == 0 ? 2.5 : i == 1 ? 5.5 : 8.4) * u, turn = 8.4 * u;
      final p = Path()
        ..moveTo(x, top)
        ..lineTo(x, turn < top ? top : turn);
      if (turn >= top) {
        p.arcToPoint(Offset(x - r, turn + r), radius: Radius.circular(r));
      } else {
        p.arcToPoint(Offset(x - r, top + r), radius: Radius.circular(r));
      }
      p.lineTo(2.5 * u, turn >= top ? turn + r : top + r);
      final m = p.computeMetrics().first;
      canvas.drawPath(
        m.extractPath(0, m.length * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3 * u
          ..color = i == 2 ? accent : line,
      );
    }
  }

  @override
  bool shouldRepaint(FluxPainter oldDelegate) => oldDelegate.line != line || oldDelegate.accent != accent || oldDelegate.t != t;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.color, this.size = 20});
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'JOBFLUX',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FluxMark(size: size * 1.25, color: color),
          SizedBox(width: size * .45),
          Text('JOBFLUX', style: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: size, letterSpacing: .2, height: 1, color: color ?? context.jf.text)),
        ]),
      );
}
