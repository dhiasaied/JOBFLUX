import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

/// Opens every page. An overflow or an exception fails the test.
void main() {
  setUpAll(loadFonts);
  for (final sample in [true, false]) {
    for (final e in routes.entries) {
      testWidgets('${e.key} ${sample ? 'with' : 'without'} example', (t) async {
        await openApp(t, e.value, size: const Size(1280, 800), text: 1.0, sample: sample);
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) await t.drag(list.last, const Offset(0, -1500), warnIfMissed: false);
        await t.pumpAndSettle();
      });
    }
  }
  testWidgets('welcome', (t) async {
    await openApp(t, '/', size: const Size(1280, 800), text: 1.0, welcomed: false);
    await tapOn(t, find.text('Get started'));
    await tapOn(t, find.text('Continue'));
  });
}
