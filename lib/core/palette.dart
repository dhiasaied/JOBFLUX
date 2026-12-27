import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The three colours a person can change. Everything else is worked out.
enum PaletteRole {
  ink('Ink', 'Headers, dark panels and text'),
  flare('Flare', 'Buttons, scores and highlights'),
  mist('Mist', 'Page background and soft fills');

  const PaletteRole(this.label, this.use);
  final String label, use;
}

@immutable
class Palette {
  const Palette(this.name, {required this.ink, required this.flare, required this.mist});
  final String name;
  final Color ink, flare, mist;

  static const ember = Palette('Ember', ink: Color(0xFF1B2033), flare: Color(0xFFFF7A4D), mist: Color(0xFFDCE3EE));
  static const presets = [
    ember,
    Palette('Harbour', ink: Color(0xFF0F2F3A), flare: Color(0xFF4FC3C8), mist: Color(0xFFD6E6E8)),
    Palette('Orchard', ink: Color(0xFF20331F), flare: Color(0xFFB5D334), mist: Color(0xFFE0E8D6)),
    Palette('Fig', ink: Color(0xFF35193A), flare: Color(0xFFE77FB3), mist: Color(0xFFEBDDEA)),
    Palette('Saffron', ink: Color(0xFF2B2420), flare: Color(0xFFF5B82E), mist: Color(0xFFE9E3D8)),
    Palette('Lapis', ink: Color(0xFF14264F), flare: Color(0xFF7FA6FF), mist: Color(0xFFDAE2F5)),
  ];

  Color of(PaletteRole r) => switch (r) { PaletteRole.ink => ink, PaletteRole.flare => flare, PaletteRole.mist => mist };

  Palette swap(PaletteRole r, Color c) => Palette(
        'Custom',
        ink: r == PaletteRole.ink ? c : ink,
        flare: r == PaletteRole.flare ? c : flare,
        mist: r == PaletteRole.mist ? c : mist,
      );

  @override
  bool operator ==(Object other) => other is Palette && other.ink == ink && other.flare == flare && other.mist == mist;
  @override
  int get hashCode => Object.hash(ink, flare, mist);
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

/// Moves [c] towards black or white until it reads on [on].
Color readable(Color c, Color on, [double target = 4.5]) {
  if (contrast(c, on) >= target) return c;
  final to = contrast(Colors.white, on) > contrast(Colors.black, on) ? Colors.white : Colors.black;
  for (var i = 1; i <= 20; i++) {
    final m = Color.lerp(c, to, i / 20)!;
    if (contrast(m, on) >= target) return m;
  }
  return to;
}

String hexOf(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

Color? parseHex(String s) {
  var t = s.trim().replaceFirst('#', '');
  if (t.length == 3) t = t.split('').map((c) => '$c$c').join();
  if (t.length != 6) return null;
  final v = int.tryParse(t, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

extension on Color {
  int toARGB32() =>
      ((a * 255).round() << 24) | ((r * 255).round() << 16) | ((g * 255).round() << 8) | (b * 255).round();
}
