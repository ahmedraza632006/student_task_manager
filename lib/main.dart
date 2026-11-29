import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'models/app_core.dart';
part 'theme/app_theme.dart';
part 'screens/auth_screens.dart';
part 'screens/task_home_page.dart';
part 'screens/analytics_page.dart';
part 'widgets/task_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.load();
  runApp(const StudentTaskManagerApp());
}
