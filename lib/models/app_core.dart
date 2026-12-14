part of 'package:student_task_manager/main.dart';

const Color primaryColor = Color(0xFF2563EB);
const Color darkColor = Color(0xFF172B4D);
const Color backgroundColor = Color(0xFFF5F8FF);
const Color surfaceColor = Color(0xFFFFFFFF);

// Local UI cache only; user accounts and tasks are stored in Supabase.
final Map<String, Map<String, String>> registeredUsers = {};
final List<StudyTask> allTasks = [];

final ValueNotifier<ThemeMode> studyFlowThemeMode = ValueNotifier(
  ThemeMode.light,
);
final ValueNotifier<bool> notificationsEnabled = ValueNotifier(true);

class AppStorage {
  static late SharedPreferences _prefs;

  // Device preferences are not your user/task database.
  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    clearUserData();

    final themePreferenceInitialized =
        _prefs.getBool('studyflow_theme_preference_initialized') ?? false;

    if (!themePreferenceInitialized) {
      await _prefs.setBool('studyflow_dark_mode', false);
      await _prefs.setBool('studyflow_theme_preference_initialized', true);
    }

    studyFlowThemeMode.value = _prefs.getBool('studyflow_dark_mode') == true
        ? ThemeMode.dark
        : ThemeMode.light;
    notificationsEnabled.value =
        _prefs.getBool('studyflow_notifications') ?? true;
  }

  static void clearUserData() {
    allTasks.clear();
    registeredUsers.clear();
  }

  static Future<void> loadUserData() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      clearUserData();
      throw StateError('Please log in to load your account.');
    }

    final email = (user.email ?? '').trim().toLowerCase();
    final profile = await client
        .from('profiles')
        .select('first_name, second_name')
        .eq('id', user.id)
        .maybeSingle();

    final firstName = (profile?['first_name'] ??
        user.userMetadata?['first_name'] ??
        '')
        .toString();
    final secondName = (profile?['second_name'] ??
        user.userMetadata?['second_name'] ??
        '')
        .toString();

    if (profile == null) {
      await client.from('profiles').upsert({
        'id': user.id,
        'first_name': firstName,
        'second_name': secondName,
      });
    }

    if (client.auth.currentUser?.id != user.id) return;
    registeredUsers.clear();
    registeredUsers[email] = {
      'firstName': firstName,
      'secondName': secondName,
      'email': email,
    };
    await loadTasks();
  }

  static Future<void> loadTasks() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      allTasks.clear();
      throw StateError('Please log in to load your tasks.');
    }

    final email = (user.email ?? '').trim().toLowerCase();
    final rows = await client
        .from('tasks')
        .select('id, title, subject, priority, due_date, is_completed, completed_at')
        .eq('user_id', user.id)
        .order('due_date');

    // Do not display a previous user's tasks if a session changed mid-request.
    if (client.auth.currentUser?.id != user.id) return;
    allTasks
      ..clear()
      ..addAll(
        rows.map((row) => StudyTask.fromSupabaseMap(row, ownerEmail: email)),
      );
  }

  static Future<void> upsertTask(StudyTask task) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) throw StateError('Please log in first.');

    await client.from('tasks').upsert(task.toSupabaseMap(user.id));
  }

  static Future<void> deleteTask(String taskId) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) throw StateError('Please log in first.');

    await client
        .from('tasks')
        .delete()
        .eq('id', taskId)
        .eq('user_id', user.id);
  }

  static Future<void> saveUsers() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) throw StateError('Please log in first.');
    final email = (user.email ?? '').trim().toLowerCase();
    final profile = registeredUsers[email];
    if (profile == null) throw StateError('Profile has not been loaded.');

    await client.from('profiles').upsert({
      'id': user.id,
      'first_name': profile['firstName'] ?? '',
      'second_name': profile['secondName'] ?? '',
    });
  }

  static Future<void> saveTheme(bool isDark) async {
    await _prefs.setBool('studyflow_dark_mode', isDark);
  }

  static Future<void> saveNotifications(bool enabled) async {
    await _prefs.setBool('studyflow_notifications', enabled);
  }
}

class StudyTask {
  StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.priority,
    required this.dueDate,
    this.ownerEmail = '',
    this.isCompleted = false,
    this.completedAt,
  });

  final String id;
  String title;
  String subject;
  String priority;
  DateTime dueDate;
  String ownerEmail;
  bool isCompleted;
  DateTime? completedAt;

  Map<String, dynamic> toSupabaseMap(String userId) => {
    'id': id,
    'user_id': userId,
    'title': title,
    'subject': subject,
    'priority': priority,
    'due_date': dueDate.toUtc().toIso8601String(),
    'is_completed': isCompleted,
    'completed_at': completedAt?.toUtc().toIso8601String(),
  };

  factory StudyTask.fromSupabaseMap(
      Map<String, dynamic> map, {
        required String ownerEmail,
      }) {
    return StudyTask(
      id: map['id'].toString(),
      title: map['title'] as String,
      subject: map['subject'] as String? ?? 'General',
      priority: map['priority'] as String? ?? 'Medium',
      dueDate: DateTime.parse(map['due_date'] as String).toLocal(),
      ownerEmail: ownerEmail,
      isCompleted: map['is_completed'] as bool? ?? false,
      completedAt: map['completed_at'] == null
          ? null
          : DateTime.parse(map['completed_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subject': subject,
    'priority': priority,
    'dueDate': dueDate.toIso8601String(),
    'ownerEmail': ownerEmail,
    'isCompleted': isCompleted,
    'completedAt': completedAt?.toIso8601String(),
  };

  factory StudyTask.fromJson(Map<String, dynamic> json) {
    return StudyTask(
      id: json['id'].toString(),
      title: json['title'] as String,
      subject: json['subject'] as String? ?? 'General',
      priority: json['priority'] as String? ?? 'Medium',
      dueDate: DateTime.parse(json['dueDate'] as String),
      ownerEmail: json['ownerEmail'] as String? ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.tryParse(json['completedAt'] as String),
    );
  }
}

String formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

bool sameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
