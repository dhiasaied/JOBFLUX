// Draws every page to build/screens for review: flutter test tool/screens_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/support.dart';
import 'shots.dart';

void main() {
  setUpAll(loadFonts);
  for (final e in routes.entries) {
    testWidgets(e.key, (t) async {
      await openApp(t, e.value);
      await shoot(t, e.key);
    });
  }
  testWidgets('welcome', (t) async {
    await openApp(t, '/', welcomed: false);
    await shoot(t, 'welcome');
    await tapOn(t, find.text('Get started'));
    await shoot(t, 'welcome_goal');
    await tapOn(t, find.text('Continue'));
    await shoot(t, 'welcome_start');
  });
  testWidgets('sheets', (t) async {
    await openApp(t, '/');
    await tapOn(t, find.byTooltip('All sections'));
    await shoot(t, 'menu');
    await openApp(t, '/search');
    await tapOn(t, find.byTooltip('Filters'));
    await shoot(t, 'filters');
    await openApp(t, '/ask');
    await tapOn(t, find.text('Remote Flutter jobs over 45k'));
    await shoot(t, 'ask_answer');
  });
  for (final r in ['home', 'person', 'pipeline', 'analytics', 'colours']) {
    testWidgets('dark $r', (t) async {
      await openApp(t, routes[r]!, mode: 'dark');
      await shoot(t, 'dark_$r');
    });
  }
  for (final r in ['home', 'search', 'pipeline', 'colours', 'person']) {
    testWidgets('wide $r', (t) async {
      await openApp(t, routes[r]!, size: const Size(1280, 800));
      await shoot(t, 'wide_$r');
    });
  }
  testWidgets('other palette', (t) async {
    await openApp(t, '/', palette: ['0F2F3A', '4FC3C8', 'D6E6E8']);
    await shoot(t, 'harbour_home');
    await openApp(t, '/', palette: ['35193A', 'E77FB3', 'EBDDEA']);
    await shoot(t, 'fig_home');
  });
}
