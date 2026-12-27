import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/palette.dart';

/// The chosen palette and light or dark mode, kept between visits.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs) {
    final parts = _prefs.getStringList('jobflux.palette');
    if (parts != null && parts.length == 3) {
      final c = parts.map(parseHex).toList();
      if (!c.contains(null)) _palette = _named(Palette('Custom', ink: c[0]!, flare: c[1]!, mist: c[2]!));
    }
    _mode = ThemeMode.values.asNameMap()[_prefs.getString('jobflux.mode')] ?? ThemeMode.system;
  }

  final SharedPreferences _prefs;
  Palette _palette = Palette.ember;
  ThemeMode _mode = ThemeMode.system;
  Palette get palette => _palette;
  ThemeMode get mode => _mode;

  static Palette _named(Palette p) => Palette.presets.where((x) => x == p).firstOrNull ?? p;

  /// Shows [p] at once. Pass [keep] false while a drag is still going on.
  void setPalette(Palette p, {bool keep = true}) {
    _palette = _named(p);
    notifyListeners();
    if (keep) _prefs.setStringList('jobflux.palette', [hexOf(p.ink), hexOf(p.flare), hexOf(p.mist)]);
  }

  void setMode(ThemeMode m) {
    _mode = m;
    notifyListeners();
    _prefs.setString('jobflux.mode', m.name);
  }
}
