part of 'package:student_task_manager/main.dart';

const Color primaryColor = Color(0xFF2563EB);
const Color darkColor = Color(0xFF172B4D);
const Color backgroundColor = Color(0xFFF5F8FF);
const Color surfaceColor = Color(0xFFFFFFFF);

final Map<String, Map<String, String>> registeredUsers = {};
final List<StudyTask> allTasks = [];

final ValueNotifier<ThemeMode> studyFlowThemeMode =
ValueNotifier(ThemeMode.light);

final ValueNotifier<bool> notificationsEnabled = ValueNotifier(true);

class AppStorage {
  static late SharedPreferences _prefs;

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();

    final savedUsers = _prefs.getString('studyflow_users');

    if (savedUsers != null) {
      final decoded = jsonDecode(savedUsers) as Map<String, dynamic>;

      registeredUsers
        ..clear()
        ..addAll(
          decoded.map(
                (key, value) => MapEntry(
              key,
              Map<String, String>.from(value as Map),
            ),
          ),
        );
    }

    final savedTasks = _prefs.getString('studyflow_tasks');

    if (savedTasks != null) {
      final decoded = jsonDecode(savedTasks) as List<dynamic>;

      allTasks
        ..clear()
        ..addAll(
          decoded.map(
                (item) => StudyTask.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ),
        );
    }

    final themePreferenceInitialized =
        _prefs.getBool('studyflow_theme_preference_initialized') ?? false;

    if (!themePreferenceInitialized) {
      await _prefs.setBool('studyflow_dark_mode', false);
      await _prefs.setBool(
        'studyflow_theme_preference_initialized',
        true,
      );
    }

    studyFlowThemeMode.value =
    _prefs.getBool('studyflow_dark_mode') == true
        ? ThemeMode.dark
        : ThemeMode.light;

    notificationsEnabled.value =
        _prefs.getBool('studyflow_notifications') ?? true;
  }

  static Future<void> saveUsers() async {
    await _prefs.setString(
      'studyflow_users',
      jsonEncode(registeredUsers),
    );
  }

  static Future<void> saveTasks() async {
    await _prefs.setString(
      'studyflow_tasks',
      jsonEncode(allTasks.map((task) => task.toJson()).toList()),
    );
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
      id: json['id'] as String,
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
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

bool sameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
