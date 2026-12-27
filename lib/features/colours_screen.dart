import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/palette.dart';
import '../core/theme.dart';
import '../state/theme_controller.dart';
import '../widgets/colour_wheel.dart';
import '../widgets/common.dart';
import '../widgets/flux_band.dart';
import '../widgets/logo.dart';
import 'shell.dart';

class ColoursScreen extends StatefulWidget {
  const ColoursScreen({super.key});
  @override
  State<ColoursScreen> createState() => _ColoursScreenState();
}

class _ColoursScreenState extends State<ColoursScreen> {
  var _role = PaletteRole.flare;
  final _hex = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _hex.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeController>(), p = t.palette, c = context.jf, color = p.of(_role);
    if (!_focus.hasFocus && _hex.text != hexOf(color)) _hex.text = hexOf(color);
    void put(Color v, {bool keep = true}) => t.setPalette(p.swap(_role, v), keep: keep);
    final tools = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final r in PaletteRole.values) ...[
          if (r.index > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true, selected: r == _role, label: '${r.label}, ${hexOf(p.of(r))}', excludeSemantics: true,
              child: Panel(
                selected: r == _role, padding: const EdgeInsets.all(8),
                onTap: () => setState(() {
                  _role = r;
                  _focus.unfocus();
                }),
                child: Column(children: [
                  Container(height: 40, decoration: BoxDecoration(color: p.of(r), borderRadius: BorderRadius.circular(7), border: Border.all(color: c.line))),
                  const SizedBox(height: 7),
                  Text(r.label, style: context.type.labelMedium),
                ]),
              ),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 10),
      Text(_role.use, textAlign: TextAlign.center, style: context.type.bodySmall),
      const SizedBox(height: 16),
      Center(child: ColourWheel(key: ValueKey(_role), color: color, onChanged: (v) => put(v, keep: false), onDone: put)),
      const SizedBox(height: 18),
      TextField(
        controller: _hex, focusNode: _focus,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F#]')), LengthLimitingTextInputFormatter(7)],
        decoration: const InputDecoration(labelText: 'Hex code', prefixText: '# '),
        onChanged: (v) {
          final x = parseHex(v);
          if (x != null && v.replaceFirst('#', '').length == 6) put(x);
        },
        onSubmitted: (v) => parseHex(v) == null ? say(context, 'Use six characters, such as FF7A4D') : put(parseHex(v)!),
      ),
    ]);
    final sets = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _Preview(),
      const SectionTitle('Ready-made sets'),
      LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 20) / 3;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final x in Palette.presets)
            SizedBox(
              width: w,
              child: Semantics(
                button: true, selected: x == p, label: x.name, excludeSemantics: true,
                child: Panel(
                  selected: x == p, padding: const EdgeInsets.all(8), onTap: () => t.setPalette(x),
                  child: Column(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: SizedBox(height: 38, child: Row(children: [Expanded(flex: 3, child: ColoredBox(color: x.ink, child: const SizedBox.expand())), Expanded(flex: 2, child: ColoredBox(color: x.flare, child: const SizedBox.expand())), Expanded(child: ColoredBox(color: x.mist, child: const SizedBox.expand()))])),
                    ),
                    const SizedBox(height: 7),
                    Text(x.name, style: context.type.labelMedium),
                  ]),
                ),
              ),
            ),
        ]);
      }),
      const SectionTitle('Light or dark'),
      Segments(items: const {ThemeMode.system: 'Automatic', ThemeMode.light: 'Light', ThemeMode.dark: 'Dark'}, value: t.mode, onChanged: t.setMode),
      const SizedBox(height: 14),
      Text('Text is darkened or lightened by itself, so it stays readable with any colour you choose.', style: context.type.bodySmall),
    ]);
    return Scaffold(
      appBar: pageBar(context, title: const Text('Colours'), actions: [
        TextButton(onPressed: p == Palette.ember ? null : () => t.setPalette(Palette.ember), child: const Text('Reset')),
        const SizedBox(width: 6),
      ]),
      body: PageBody(width: 940, children: [
        if (context.wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: tools), const SizedBox(width: 32), Expanded(child: sets)]) else ...[tools, const SizedBox(height: 24), sets],
      ]),
    );
  }
}

/// A small sample of the app in the current colours.
class _Preview extends StatelessWidget {
  const _Preview();
  @override
  Widget build(BuildContext context) {
    final c = context.jf;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Panel(
          color: c.panel, border: c.panel,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerLeft, child: Wordmark(color: c.onPanel, size: 16)),
            const SizedBox(height: 14),
            FluxBand(counts: const [2, 3, 1, 2, 1, 1], onStage: (_) {}),
            const SizedBox(height: 8),
            FilledButton(onPressed: () {}, child: const Text('Add to pipeline')),
          ]),
        ),
      ),
    );
  }
}
