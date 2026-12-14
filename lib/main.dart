import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'models/app_core.dart';
part 'theme/app_theme.dart';
part 'screens/auth_screens.dart';
part 'screens/task_home_page.dart';
part 'screens/analytics_page.dart';
part 'widgets/task_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://gkuxdbglsiuysbfdhnqv.supabase.co',
    publishableKey: 'sb_publishable_YaBhVqWSyy_NdclKG6af8Q_HefxSgrx',
  );

  await AppStorage.load();

  runApp(const StudentTaskManagerApp());
}
