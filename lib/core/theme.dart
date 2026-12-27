import 'package:flutter/material.dart';
import 'palette.dart';

/// Every colour a widget may use, worked out from one [Palette].
@immutable
class JfColors extends ThemeExtension<JfColors> {
  const JfColors({
    required this.bg, required this.surface, required this.sunken, required this.line, required this.text,
    required this.soft, required this.panel, required this.onPanel, required this.panelSoft, required this.panelLine,
    required this.flare, required this.onFlare, required this.flareText, required this.flareTint, required this.tint,
    required this.good, required this.goodTint, required this.warn, required this.warnTint, required this.bad,
    required this.badTint, required this.stages,
  });

  final Color bg, surface, sunken, line, text, soft;
  final Color panel, onPanel, panelSoft, panelLine;
  final Color flare, onFlare, flareText, flareTint, tint;
  final Color good, goodTint, warn, warnTint, bad, badTint;

  /// One colour per pipeline stage, from quiet to loud.
  final List<Color> stages;

  factory JfColors.from(Palette p, Brightness b) {
    final dark = b == Brightness.dark;
    // A light "ink" would leave panels without contrast, so it is deepened.
    final ink = readable(p.ink, Colors.white, 9);
    // Likewise a dark "mist" is lifted, because dark text sits on it.
    final mist = dark ? p.mist : readable(p.mist, Colors.black, 12);
    final flare = p.flare;
    final surface = dark ? Color.lerp(ink, Colors.black, .28)! : Colors.white;
    final bg = dark ? Color.lerp(ink, Colors.black, .52)! : Color.lerp(mist, Colors.white, .62)!;
    final sunken = dark ? Color.lerp(ink, Colors.white, .05)! : Color.lerp(mist, Colors.white, .42)!;
    final text = dark ? readable(Color.lerp(mist, Colors.white, .6)!, sunken, 11) : readable(ink, sunken, 10);
    final soft = readable(Color.lerp(text, sunken, .38)!, sunken, 4.6);
    final panel = dark ? Color.lerp(ink, Colors.white, .07)! : ink;
    final onPanel = readable(Colors.white, panel, 9);
    final tint = dark ? Color.lerp(surface, mist, .17)! : mist;
    Color status(int light, int night) => readable(Color(dark ? night : light), sunken);
    Color wash(Color c) => Color.lerp(surface, c, dark ? .2 : .13)!;
    final good = status(0xFF17754C, 0xFF6BD3A2);
    final warn = status(0xFF8A5A00, 0xFFF0BE5C);
    final bad = status(0xFFB3263C, 0xFFFF9AA7);
    final far = dark ? Color.lerp(mist, Colors.white, .1)! : ink;
    final near = dark ? Color.lerp(surface, mist, .3)! : Color.lerp(mist, ink, .16)!;
    return JfColors(
      bg: bg, surface: surface, sunken: sunken, text: text, soft: soft,
      line: Color.lerp(surface, text, dark ? .17 : .13)!,
      panel: panel, onPanel: onPanel,
      panelSoft: readable(Color.lerp(onPanel, panel, .32)!, panel),
      panelLine: Color.lerp(panel, onPanel, .2)!,
      flare: flare,
      onFlare: contrast(ink, flare) >= 4.5 ? ink : readable(ink, flare),
      flareText: readable(flare, sunken),
      flareTint: Color.lerp(surface, flare, dark ? .22 : .16)!,
      tint: tint,
      good: good, goodTint: wash(good), warn: warn, warnTint: wash(warn), bad: bad, badTint: wash(bad),
      stages: [near, Color.lerp(near, far, .33)!, Color.lerp(near, far, .66)!, far, flare, good],
    );
  }

  /// Text colour for a label placed on [fill].
  Color on(Color fill) => contrast(Colors.white, fill) >= 4.5 ? Colors.white : readable(panel, fill);

  @override
  JfColors copyWith() => this;

  @override
  JfColors lerp(JfColors? other, double t) {
    final o = other;
    if (o == null) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return JfColors(
      bg: m(bg, o.bg), surface: m(surface, o.surface), sunken: m(sunken, o.sunken), line: m(line, o.line),
      text: m(text, o.text), soft: m(soft, o.soft), panel: m(panel, o.panel), onPanel: m(onPanel, o.onPanel),
      panelSoft: m(panelSoft, o.panelSoft), panelLine: m(panelLine, o.panelLine), flare: m(flare, o.flare),
      onFlare: m(onFlare, o.onFlare), flareText: m(flareText, o.flareText), flareTint: m(flareTint, o.flareTint),
      tint: m(tint, o.tint), good: m(good, o.good), goodTint: m(goodTint, o.goodTint), warn: m(warn, o.warn),
      warnTint: m(warnTint, o.warnTint), bad: m(bad, o.bad), badTint: m(badTint, o.badTint),
      stages: [for (var i = 0; i < stages.length; i++) m(stages[i], o.stages[i])],
    );
  }
}

extension JfContext on BuildContext {
  JfColors get jf => Theme.of(this).extension<JfColors>()!;
  TextTheme get type => Theme.of(this).textTheme;
  bool get wide => MediaQuery.sizeOf(this).width >= 900;
  bool get calm => MediaQuery.disableAnimationsOf(this);
}

const radius = 10.0;
const display = 'FunnelDisplay';

ThemeData buildTheme(Palette p, Brightness b) {
  final c = JfColors.from(p, b);
  TextStyle d(double s, FontWeight w, [double ls = -.4]) =>
      TextStyle(fontFamily: display, fontSize: s, fontWeight: w, height: 1.12, letterSpacing: ls, color: c.text);
  TextStyle t(double s, FontWeight w, [Color? col]) =>
      TextStyle(fontFamily: 'FunnelSans', fontSize: s, fontWeight: w, height: 1.4, letterSpacing: 0, color: col ?? c.text);
  final type = TextTheme(
    displaySmall: d(38, FontWeight.w600, -1),
    headlineMedium: d(28, FontWeight.w600, -.7),
    headlineSmall: d(22, FontWeight.w600),
    titleLarge: d(18, FontWeight.w600, -.2),
    titleMedium: t(15.5, FontWeight.w600),
    bodyLarge: t(16, FontWeight.w400),
    bodyMedium: t(14.5, FontWeight.w400),
    bodySmall: t(13, FontWeight.w400, c.soft),
    labelLarge: t(14.5, FontWeight.w600),
    labelMedium: t(13, FontWeight.w600),
    labelSmall: t(12, FontWeight.w500, c.soft),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
  OutlineInputBorder border(Color col, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: col, width: w));
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: 'FunnelSans',
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.surface,
    colorScheme: ColorScheme(
      brightness: b, primary: c.flare, onPrimary: c.onFlare, secondary: c.panel, onSecondary: c.onPanel,
      error: c.bad, onError: c.surface, surface: c.surface, onSurface: c.text, onSurfaceVariant: c.soft,
      outline: c.soft, outlineVariant: c.line, surfaceContainerHighest: c.sunken, secondaryContainer: c.flareTint,
      onSecondaryContainer: c.text, surfaceTint: Colors.transparent,
    ),
    textTheme: type,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.text, size: 22),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg, foregroundColor: c.text, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: type.headlineSmall,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.flare, foregroundColor: c.onFlare, disabledBackgroundColor: c.sunken,
        disabledForegroundColor: c.soft, minimumSize: const Size(48, 48), shape: shape, textStyle: type.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text, minimumSize: const Size(48, 48), shape: shape, textStyle: type.labelLarge,
        side: BorderSide(color: c.line), padding: const EdgeInsets.symmetric(horizontal: 16), backgroundColor: c.surface,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.text, minimumSize: const Size(48, 48), shape: shape, textStyle: type.labelLarge),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: c.text, minimumSize: const Size(48, 48))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: c.surface, isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: type.bodyMedium!.copyWith(color: c.soft), labelStyle: type.bodyMedium!.copyWith(color: c.soft),
      floatingLabelStyle: type.labelMedium!.copyWith(color: c.soft),
      border: border(c.line), enabledBorder: border(c.line), focusedBorder: border(c.text, 1.6),
      errorBorder: border(c.bad), focusedErrorBorder: border(c.bad, 1.6),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.panel, contentTextStyle: type.bodyMedium!.copyWith(color: c.onPanel), shape: shape,
      actionTextColor: readable(c.flare, c.panel), behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface, showDragHandle: true, dragHandleColor: c.line, constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      titleTextStyle: type.headlineSmall, contentTextStyle: type.bodyMedium,
    ),
    popupMenuTheme: PopupMenuThemeData(color: c.surface, shape: shape, textStyle: type.bodyMedium, elevation: 6),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onFlare : c.soft),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.flare : c.sunken),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.flare : c.soft),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.flare : Colors.transparent),
      checkColor: WidgetStatePropertyAll(c.onFlare),
      side: BorderSide(color: c.soft, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.flare, inactiveTrackColor: c.tint, thumbColor: c.panel, overlayColor: c.flareTint, trackHeight: 5,
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: c.text, selectionColor: c.flare.withValues(alpha: .35), selectionHandleColor: c.flareText),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsLike(),
      TargetPlatform.windows: FadeForwardsLike(),
      TargetPlatform.linux: FadeForwardsLike(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}

/// New pages rise a little and fade in.
class FadeForwardsLike extends PageTransitionsBuilder {
  const FadeForwardsLike();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (context.calm) return child;
    final e = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: e,
      child: SlideTransition(position: Tween(begin: const Offset(0, .035), end: Offset.zero).animate(e), child: child),
    );
  }
}
