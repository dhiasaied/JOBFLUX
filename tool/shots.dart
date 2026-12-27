import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Saves what is on the test screen to build/screens/[name].png.
Future<void> shoot(WidgetTester t, String name) async {
  // Real shadows for the picture; tests draw them as solid frames.
  debugDisableShadows = false;
  t.binding.reassembleApplication();
  await t.pump(const Duration(milliseconds: 100));
  final RenderObject view = t.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  await t.runAsync(() async {
    final img = await layer.toImage(ui.Offset.zero & t.view.physicalSize, pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/screens/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}
