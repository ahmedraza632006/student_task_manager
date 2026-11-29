import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;
import 'database/database_helper.dart';
part 'models/app_core.dart';
part 'theme/app_theme.dart';
part 'screens/auth_screens.dart';
part 'screens/task_home_page.dart';
part 'screens/analytics_page.dart';
part 'widgets/task_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (defaultTargetPlatform == TargetPlatform.windows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final directory = await getApplicationSupportDirectory();

    await databaseFactory.setDatabasesPath(p.join(directory.path, 'databases'));
  }

  await AppStorage.load();

  runApp(const StudentTaskManagerApp());
}
