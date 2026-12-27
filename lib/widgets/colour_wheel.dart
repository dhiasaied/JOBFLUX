import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/palette.dart';
import '../core/theme.dart';

/// A hue ring around a square of saturation and brightness.
class ColourWheel extends StatefulWidget {
  const ColourWheel({super.key, required this.color, required this.onChanged, required this.onDone, this.size = 264});
  final Color color;
  final ValueChanged<Color> onChanged, onDone;
  final double size;
  @override
  State<ColourWheel> createState() => _ColourWheelState();
}

class _ColourWheelState extends State<ColourWheel> {
  late HSVColor _hsv = HSVColor.fromColor(widget.color);
  bool? _ring;

  @override
  void didUpdateWidget(ColourWheel old) {
    super.didUpdateWidget(old);
    // Keep the hue while dragging through grey, where it cannot be read back.
    if (hexOf(widget.color) != hexOf(_hsv.toColor())) _hsv = HSVColor.fromColor(widget.color);
  }

  double get _band => widget.size * .1;
  double get _half => (widget.size / 2 - _band - 10) / math.sqrt2;

  void _move(Offset p, {bool start = false}) {
    final d = p - Offset(widget.size / 2, widget.size / 2);
    if (start) {
      final far = d.distance;
      _ring = far > widget.size / 2 - _band - 8 && far < widget.size / 2 + 12 ? true : d.dx.abs() < _half + 10 && d.dy.abs() < _half + 10 ? false : null;
    }
    if (_ring == null) return;
    setState(() {
      _hsv = _ring!
          ? _hsv.withHue((d.direction * 180 / math.pi + 450) % 360)
          : _hsv.withSaturation(((d.dx / _half + 1) / 2).clamp(0, 1)).withValue(((1 - d.dy / _half) / 2).clamp(0, 1));
    });
    widget.onChanged(_hsv.toColor());
  }

  void _step(double by) {
    setState(() => _hsv = _hsv.withHue((_hsv.hue + by + 360) % 360));
    widget.onDone(_hsv.toColor());
  }

  @override
  Widget build(BuildContext context) => Semantics(
        slider: true,
        label: 'Hue',
        value: '${_hsv.hue.round()} degrees',
        increasedValue: '${((_hsv.hue + 10) % 360).round()} degrees',
        decreasedValue: '${((_hsv.hue + 350) % 360).round()} degrees',
        onIncrease: () => _step(10),
        onDecrease: () => _step(-10),
        child: GestureDetector(
          // Two drag directions instead of one pan: these win against the
          // page's own scrolling, so the page stays still.
          onVerticalDragDown: (e) => _move(e.localPosition, start: true),
          onTapUp: (_) => widget.onDone(_hsv.toColor()),
          onVerticalDragUpdate: (e) => _move(e.localPosition),
          onVerticalDragEnd: (_) => widget.onDone(_hsv.toColor()),
          onHorizontalDragUpdate: (e) => _move(e.localPosition),
          onHorizontalDragEnd: (_) => widget.onDone(_hsv.toColor()),
          child: CustomPaint(size: Size.square(widget.size), painter: _WheelPainter(_hsv, _band, _half, context.jf.surface, context.jf.text)),
        ),
      );
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.hsv, this.band, this.half, this.paper, this.edge);
  final HSVColor hsv;
  final double band, half;
  final Color paper, edge;

  void _knob(Canvas canvas, Offset o, Color fill) {
    canvas.drawCircle(o, 13, Paint()..color = edge);
    canvas.drawCircle(o, 11.5, Paint()..color = paper);
    canvas.drawCircle(o, 8.5, Paint()..color = fill);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.center(Offset.zero), r = size.width / 2 - band / 2 - 2;
    canvas.save();
    canvas.translate(mid.dx, mid.dy);
    canvas.rotate(-math.pi / 2);
    canvas.drawCircle(
      Offset.zero, r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band
        ..shader = SweepGradient(colors: [for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360, 1, 1).toColor()])
            .createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.restore();
    final box = Rect.fromCenter(center: mid, width: half * 2, height: half * 2);
    final rr = RRect.fromRectAndRadius(box, const Radius.circular(8));
    canvas.drawRRect(rr, Paint()..shader = LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()]).createShader(box));
    canvas.drawRRect(rr, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xFF000000)]).createShader(box));
    final a = (hsv.hue - 90) * math.pi / 180;
    _knob(canvas, mid + Offset(math.cos(a), math.sin(a)) * r, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor());
    _knob(canvas, Offset(box.left + hsv.saturation * box.width, box.bottom - hsv.value * box.height), hsv.toColor());
  }

  @override
  bool shouldRepaint(_WheelPainter o) => o.hsv != hsv || o.paper != paper || o.edge != edge;
}
