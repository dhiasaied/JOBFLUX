import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jobflux/app.dart';
import 'package:jobflux/data/workspace_store.dart';
import 'package:jobflux/domain/models.dart';
import 'package:jobflux/state/workspace.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Tuesday morning, so tests never depend on the real date.
final tuesday = DateTime(2026, 9, 15, 10);

class MemoryStore implements WorkspaceStore {
  MemoryStore([this.text]);
  String? text, broken;
  @override
  String? read() => text;
  @override
  Future<void> write(String json) async => text = json;
  @override
  Future<void> keepBroken(String json) async => broken = json;
}

const goal = Goal(skills: {'Flutter', 'Dart'});

Workspace makeSpace({bool sample = true, DateTime Function()? clock, MemoryStore? store}) =>
    Workspace(store ?? MemoryStore(), clock: clock ?? () => tuesday)..welcome(name: 'Dhia Saied', goal: goal, sample: sample);

Future<void> loadFonts() async {
  for (final (family, files) in const [
    ('FunnelDisplay', ['FunnelDisplay-500', 'FunnelDisplay-600', 'FunnelDisplay-700']),
    ('FunnelSans', ['FunnelSans-400', 'FunnelSans-500', 'FunnelSans-600', 'FunnelSans-700']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await l.load();
  }
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<Workspace> openApp(WidgetTester t, String route, {Size size = const Size(390, 844), double text = 1, bool welcomed = true, bool sample = true, String mode = 'light', bool calm = true, List<String>? palette}) async {
  final store = MemoryStore();
  if (welcomed) makeSpace(sample: sample, store: store);
  SharedPreferences.setMockInitialValues({if (store.text != null) PrefsStore.key: store.text!, 'jobflux.mode': mode, if (palette != null) 'jobflux.palette': palette});
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: calm);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(JobfluxApp(prefs: await SharedPreferences.getInstance(), clock: () => tuesday, start: route, key: UniqueKey()));
  await t.pumpAndSettle();
  return space(t);
}

Workspace space(WidgetTester t) => t.element(find.byType(Scaffold).first).read<Workspace>();
void go(WidgetTester t, String route) => GoRouter.of(t.element(find.byType(Scaffold).last)).go(route);

Future<void> tapOn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

/// Every page, with ids from the example workspace.
const routes = {
  'home': '/', 'search': '/search', 'sequences': '/sequences', 'tasks': '/tasks', 'pipeline': '/pipeline', 'person': '/person/p9', 'person_hidden': '/person/p7',
  'company': '/company/marrow', 'job': '/job/j0', 'job_new': '/job/j20', 'application': '/application/a1', 'sequence': '/sequence/s1', 'sequence_edit': '/sequence/s1/edit',
  'sequence_new': '/sequence/new', 'write': '/write?person=p9', 'call': '/call?person=p35', 'queue': '/queue', 'lists': '/lists', 'list': '/list/l2', 'emails': '/emails',
  'interviews': '/interviews', 'interview': '/interview/i1', 'automations': '/automations', 'analytics': '/analytics', 'goal': '/goal', 'colours': '/colours', 'settings': '/settings', 'ask': '/ask',
};
