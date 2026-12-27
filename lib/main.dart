import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Funnel Display', 'Funnel Sans'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(JobfluxApp(prefs: await SharedPreferences.getInstance()));
}
