import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local/app_database.dart';

Future<void> main() async {
  // runApp-аас өмнө plugin (shared_preferences, sqflite) ашиглахад заавал.
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final database = await openAppDatabase();
  runApp(ShopLiteApp(prefs: prefs, database: database));
}
