
part of 'package:student_task_manager/main.dart';

const Color primaryColor = Color(0xFF2563EB);
const Color darkColor = Color(0xFF172B4D);
const Color backgroundColor = Color(0xFFF5F8FF);
const Color surfaceColor = Color(0xFFFFFFFF);

final Map<String, Map<String, String>> registeredUsers = {};
final List<StudyTask> allTasks = [];

final ValueNotifier<ThemeMode> studyFlowThemeMode = ValueNotifier(
  ThemeMode.light,
);

final ValueNotifier<bool> notificationsEnabled = ValueNotifier(true);

class AppStorage {
  static late SharedPreferences _prefs;

  static Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();

    final db = await DatabaseHelper.instance.database;

    final migrationCompleted =
        _prefs.getBool('studyflow_sqlite_migration_completed') ?? false;

    if (!migrationCompleted) {
      final savedUsers = _prefs.getString('studyflow_users');

      final savedTasks = _prefs.getString('studyflow_tasks');

      await db.transaction((txn) async {
        if (savedUsers != null) {
          final decoded = jsonDecode(savedUsers) as Map<String, dynamic>;

          for (final entry in decoded.entries) {
            final user = Map<String, dynamic>.from(
              entry.value as Map,
            );

            await txn.insert(
              'users',
              {
                'firstName': user['firstName'] ?? '',
                'secondName': user['secondName'] ?? '',
                'email': user['email'] ?? entry.key,
                'password': user['password'] ?? '',
              },
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }

        if (savedTasks != null) {
          final decoded = jsonDecode(savedTasks) as List<dynamic>;

          for (final item in decoded) {
            final task = StudyTask.fromJson(
              Map<String, dynamic>.from(item as Map),
            );

            await txn.insert(
              'tasks',
              task.toDatabaseMap(),
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }
      });

      await _prefs.setBool(
        'studyflow_sqlite_migration_completed',
        true,
      );
    }

    final savedUsersFromDatabase = await db.query('users');

    registeredUsers
      ..clear()
      ..addEntries(
        savedUsersFromDatabase.map((user) {
          final email = user['email'] as String;

          return MapEntry(
            email,
            {
              'firstName': user['firstName'] as String,
              'secondName': user['secondName'] as String,
              'email': email,
              'password': user['password'] as String,
            },
          );
        }),
      );

    final savedTasksFromDatabase = await db.query('tasks');

    allTasks
      ..clear()
      ..addAll(
        savedTasksFromDatabase.map(
              (task) => StudyTask.fromDatabaseMap(task),
        ),
      );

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

  static Future<void> saveUsers() async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      for (final entry in registeredUsers.entries) {
        final user = entry.value;

        await txn.insert(
          'users',
          {
            'firstName': user['firstName'] ?? '',
            'secondName': user['secondName'] ?? '',
            'email': user['email'] ?? entry.key,
            'password': user['password'] ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  static Future<void> saveTasks() async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      await txn.delete('tasks');

      for (final task in allTasks) {
        await txn.insert(
          'tasks',
          task.toDatabaseMap(),
        );
      }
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

  Map<String, dynamic> toDatabaseMap() => {
    'id': id,
    'title': title,
    'subject': subject,
    'priority': priority,
    'dueDate': dueDate.toIso8601String(),
    'ownerEmail': ownerEmail,
    'isCompleted': isCompleted ? 1 : 0,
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

  factory StudyTask.fromDatabaseMap(Map<String, dynamic> map) {
    return StudyTask(
      id: map['id'].toString(),
      title: map['title'] as String,
      subject: map['subject'] as String? ?? 'General',
      priority: map['priority'] as String? ?? 'Medium',
      dueDate: DateTime.parse(map['dueDate'] as String),
      ownerEmail: map['ownerEmail'] as String? ?? '',
      isCompleted: (map['isCompleted'] as int? ?? 0) == 1,
      completedAt: map['completedAt'] == null
          ? null
          : DateTime.tryParse(map['completedAt'] as String),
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
