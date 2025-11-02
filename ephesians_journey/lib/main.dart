import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/journey_app.dart';
import 'providers/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsController().load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const JourneyApp());
}
