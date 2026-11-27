import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorage.load();
  runApp(const StudentTaskManagerApp());
}

const Color primaryColor = Color(0xFF2563EB);
const Color darkColor = Color(0xFF172B4D);
const Color backgroundColor = Color(0xFFF5F8FF);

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
        ..addAll(decoded.map(
              (key, value) => MapEntry(
            key,
            Map<String, String>.from(value as Map),
          ),
        ));
    }

    final savedTasks = _prefs.getString('studyflow_tasks');
    if (savedTasks != null) {
      final decoded = jsonDecode(savedTasks) as List<dynamic>;
      allTasks
        ..clear()
        ..addAll(decoded.map(
              (item) => StudyTask.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ));
    }

    studyFlowThemeMode.value =
    _prefs.getBool('studyflow_dark_mode') == true
        ? ThemeMode.dark
        : ThemeMode.light;
    notificationsEnabled.value =
        _prefs.getBool('studyflow_notifications') ?? true;
  }

  static Future<void> saveUsers() async {
    await _prefs.setString('studyflow_users', jsonEncode(registeredUsers));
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
  });

  final String id;
  String title;
  String subject;
  String priority;
  DateTime dueDate;
  String ownerEmail;
  bool isCompleted;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subject': subject,
    'priority': priority,
    'dueDate': dueDate.toIso8601String(),
    'ownerEmail': ownerEmail,
    'isCompleted': isCompleted,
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
    );
  }
}

String formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

bool sameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class StudentTaskManagerApp extends StatelessWidget {
  const StudentTaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: studyFlowThemeMode,
      builder: (context, mode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'StudyFlow',
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: backgroundColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryColor,
              brightness: Brightness.light,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: backgroundColor,
              foregroundColor: darkColor,
              elevation: 0,
              centerTitle: false,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xFFDFE7F3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide:
                const BorderSide(color: primaryColor, width: 1.5),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: primaryColor,
              brightness: Brightness.dark,
            ),
            appBarTheme: const AppBarTheme(elevation: 0),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          home: const WelcomePage(),
        );
      },
    );
  }
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEFF6FF), Color(0xFFF5F8FF), Colors.white],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.checklist_rounded,
                            color: primaryColor,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 11),
                        const Text(
                          'STUDYFLOW',
                          style: TextStyle(
                            color: darkColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Center(
                      child: Container(
                        height: 215,
                        width: 215,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF60A5FA), primaryColor],
                          ),
                          borderRadius: BorderRadius.circular(55),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x333F35C9),
                              blurRadius: 30,
                              offset: Offset(0, 16),
                            ),
                          ],
                        ),
                        child: const Hero(
                          tag: 'studyflow-logo',
                          child: Icon(
                            Icons.task_alt_rounded,
                            color: Colors.white,
                            size: 105,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 38),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'YOUR PERSONAL STUDY PLANNER',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Your goals.\nYour pace.\nYour success.',
                      style: TextStyle(
                        color: darkColor,
                        fontSize: 36,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Keep assignments organized, set priorities, '
                          'and never lose track of a deadline.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Get Started',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 9),
                            Icon(Icons.arrow_forward_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Center(
                      child: Text(
                        'A LITTLE PROGRESS EVERY DAY',
                        style: TextStyle(
                          color: Colors.black45,
                          letterSpacing: 1.5,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim().toLowerCase();
    final user = registeredUsers[email];

    if (user == null || user['password'] != _passwordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account not found or password is incorrect.'),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TaskHomePage(
          userName:
          '${user['firstName'] ?? ''} ${user['secondName'] ?? ''}'.trim(),
          userEmail: email,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 66,
                  width: 66,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Hero(
                    tag: 'studyflow-logo',
                    child: Icon(
                      Icons.school_rounded,
                      color: primaryColor,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Welcome back!',
                  style: TextStyle(
                    fontSize: 30,
                    color: darkColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to organize your study tasks.',
                  style: TextStyle(color: Colors.black54, fontSize: 15),
                ),
                const SizedBox(height: 32),
                const Text('Email address',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'student@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                const Text('Password',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Use at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Login',
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        "Don't have an account? ",
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      TextButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignUpPage(),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        child: const Text(
                          'Sign Up Now',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _secondName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  @override
  void dispose() {
    _firstName.dispose();
    _secondName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _nameValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required';
    return null;
  }

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your email';
    final email = value.trim().toLowerCase();
    if (!email.contains('@') || !email.contains('.')) {
      return 'Enter a valid email address';
    }
    if (registeredUsers.containsKey(email)) {
      return 'This email is already registered';
    }
    return null;
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _email.text.trim().toLowerCase();
    registeredUsers[email] = {
      'firstName': _firstName.text.trim(),
      'secondName': _secondName.text.trim(),
      'email': email,
      'password': _password.text,
    };
    await AppStorage.saveUsers();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Account created successfully! Please log in.'),
      ),
    );
    Navigator.pop(context);
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: darkColor,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Create account',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 66,
                  width: 66,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: primaryColor,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Create your account',
                  style: TextStyle(
                    color: darkColor,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign up to start organizing your study tasks.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 28),
                _label('First Name'),
                TextFormField(
                  controller: _firstName,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Enter your first name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: _nameValidator,
                ),
                const SizedBox(height: 18),
                _label('Second Name'),
                TextFormField(
                  controller: _secondName,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Enter your second name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: _nameValidator,
                ),
                const SizedBox(height: 18),
                _label('Email Address'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'student@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: _emailValidator,
                ),
                const SizedBox(height: 18),
                _label('Password'),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    hintText: 'Create a password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Create a password';
                    if (value.length < 6) return 'Use at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _label('Confirm Password'),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _hideConfirmPassword,
                  decoration: InputDecoration(
                    hintText: 'Re-enter your password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_hideConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(
                            () => _hideConfirmPassword = !_hideConfirmPassword,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Confirm your password';
                    }
                    if (value != _password.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Create Account',
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({
    super.key,
    required this.userName,
    required this.userEmail,
  });

  final String userName;
  final String userEmail;

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  late String _currentUserName;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentUserName = widget.userName;
  }
  String _taskFilter = 'All';
  String _searchQuery = '';
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();

  List<StudyTask> get _myTasks => allTasks
      .where((task) => task.ownerEmail == widget.userEmail || task.ownerEmail.isEmpty)
      .toList();

  int get _completedCount =>
      _myTasks.where((task) => task.isCompleted).length;

  int get _pendingCount =>
      _myTasks.where((task) => !task.isCompleted).length;

  int get _overdueCount => _myTasks
      .where((task) =>
  !task.isCompleted && task.dueDate.isBefore(DateTime.now()) &&
      !sameDay(task.dueDate, DateTime.now()))
      .length;

  double get _progress =>
      _myTasks.isEmpty ? 0 : _completedCount / _myTasks.length;

  Future<void> _saveAndRefresh() async {
    await AppStorage.saveTasks();
    if (mounted) setState(() {});
  }

  Future<void> _addTask({StudyTask? task}) async {
    final result = await showDialog<StudyTask>(
      context: context,
      builder: (_) => TaskDialog(task: task, ownerEmail: widget.userEmail),
    );

    if (result == null) return;

    setState(() {
      if (task == null) {
        allTasks.add(result);
      } else {
        final index = allTasks.indexWhere((item) => item.id == task.id);
        if (index != -1) allTasks[index] = result;
      }
    });
    await AppStorage.saveTasks();
  }

  Future<void> _deleteTask(StudyTask task) async {
    setState(() => allTasks.removeWhere((item) => item.id == task.id));
    await AppStorage.saveTasks();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task deleted')),
    );
  }

  Future<void> _toggleTask(StudyTask task, bool? value) async {
    setState(() => task.isCompleted = value ?? false);
    await AppStorage.saveTasks();
  }

  List<StudyTask> get _filteredTasks {
    final result = _myTasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      ) ||
          task.subject.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesFilter = _taskFilter == 'All' ||
          (_taskFilter == 'Pending' && !task.isCompleted) ||
          (_taskFilter == 'Completed' && task.isCompleted);
      return matchesSearch && matchesFilter;
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });
    return result;
  }

  void _goToSection(int index) {
    setState(() => _selectedIndex = index);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out of StudyFlow?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const WelcomePage()),
            (route) => false,
      );
    }
  }

  void _showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String get _sectionTitle {
    switch (_selectedIndex) {
      case 1:
        return 'My Tasks';
      case 2:
        return 'Calendar';
      case 3:
        return 'My Profile';
      default:
        return 'StudyFlow';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHome(),
      _buildTasks(),
      _buildCalendar(),
      _buildProfile(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _sectionTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _showInfo(
              'Notifications',
              notificationsEnabled.value
                  ? 'Task reminder preferences are enabled.'
                  : 'Task reminder preferences are currently disabled.',
            ),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      drawer: _buildDrawer(),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      floatingActionButton: _selectedIndex == 1 || _selectedIndex == 0
          ? FloatingActionButton.extended(
        onPressed: () => _addTask(),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task'),
      )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'My Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    final firstLetter =
    _currentUserName.isEmpty ? 'S' : _currentUserName[0].toUpperCase();

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF60A5FA), primaryColor],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: Colors.white,
                    child: Text(
                      firstLetter,
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    _currentUserName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.userEmail,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'STUDYFLOW',
                    style: TextStyle(
                      color: Colors.white,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            _drawerItem(Icons.home_outlined, 'Home', 0),
            _drawerItem(Icons.checklist_outlined, 'My Tasks', 1),
            _drawerItem(Icons.calendar_month_outlined, 'Calendar', 2),
            _drawerItem(Icons.person_outline_rounded, 'Profile', 3),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 3);
                _showInfo(
                  'Settings',
                  'Use the Settings section on your Profile page to change '
                      'the theme and reminder preferences.',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About StudyFlow'),
              onTap: () {
                Navigator.pop(context);
                _showInfo(
                  'About StudyFlow',
                  'StudyFlow is a student task manager that helps you '
                      'organize assignments, manage deadlines, and track progress.',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('Help & Support'),
              onTap: () {
                Navigator.pop(context);
                _showInfo(
                  'Help & Support',
                  'Use Add Task to create an assignment. Open a task to edit '
                      'it, tick the checkbox when it is complete, or use the '
                      'search and filters to find tasks.',
                );
              },
            ),
            const Spacer(),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                'Log out',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, int index) {
    final selected = _selectedIndex == index;
    return ListTile(
      leading: Icon(icon, color: selected ? primaryColor : null),
      title: Text(
        title,
        style: TextStyle(
          color: selected ? primaryColor : null,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      onTap: () {
        Navigator.pop(context);
        setState(() => _selectedIndex = index);
      },
    );
  }

  Widget _buildHome() {
    final upcoming = _myTasks
        .where((task) => !task.isCompleted)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final greetingName =
    _currentUserName.trim().isEmpty ? 'Student' : _currentUserName.split(' ').first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
      children: [
        Text(
          'Hello, $greetingName 👋',
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          'Ready to make today productive?',
          style: TextStyle(color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF60A5FA), primaryColor],
            ),
            borderRadius: BorderRadius.circular(23),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.22),
                blurRadius: 18,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR PRODUCTIVITY',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${(_progress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$_completedCount of ${_myTasks.length} tasks done',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 9,
                  backgroundColor: Colors.white.withOpacity(0.25),
                  valueColor:
                  const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Small steps lead to big achievements.',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Total tasks',
                value: '${_myTasks.length}',
                icon: Icons.assignment_outlined,
                color: primaryColor,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _StatCard(
                title: 'Pending',
                value: '$_pendingCount',
                icon: Icons.pending_actions_rounded,
                color: const Color(0xFFE59B2F),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Completed',
                value: '$_completedCount',
                icon: Icons.task_alt_rounded,
                color: const Color(0xFF159B74),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _StatCard(
                title: 'Overdue',
                value: '$_overdueCount',
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFE05B62),
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Upcoming tasks',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => setState(() => _selectedIndex = 1),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (upcoming.isEmpty)
          const _EmptyState(
            icon: Icons.event_available_rounded,
            title: 'You are all caught up!',
            message: 'Add a task to start planning your study schedule.',
          )
        else
          ...upcoming.take(3).map(
                (task) => TaskCard(
              task: task,
              onToggle: (value) => _toggleTask(task, value),
              onEdit: () => _addTask(task: task),
              onDelete: () => _deleteTask(task),
            ),
          ),
      ],
    );
  }

  Widget _buildTasks() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: const InputDecoration(
              hintText: 'Search tasks or subjects...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Row(
            children: ['All', 'Pending', 'Completed'].map((filter) {
              final selected = _taskFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(filter),
                  selected: selected,
                  selectedColor: primaryColor.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: selected ? primaryColor : null,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _taskFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: _filteredTasks.isEmpty
              ? const _EmptyState(
            icon: Icons.checklist_rounded,
            title: 'No tasks found',
            message: 'Add a task or change your search and filters.',
          )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
            itemCount: _filteredTasks.length,
            itemBuilder: (context, index) {
              final task = _filteredTasks[index];
              return TaskCard(
                task: task,
                onToggle: (value) => _toggleTask(task, value),
                onEdit: () => _addTask(task: task),
                onDelete: () => _deleteTask(task),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar() {
    final daysInMonth =
    DateUtils.getDaysInMonth(_calendarMonth.year, _calendarMonth.month);
    final firstWeekday =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1).weekday;
    final cells = firstWeekday - 1 + daysInMonth;
    final rowCount = (cells / 7).ceil();
    final selectedTasks = _myTasks
        .where((task) => sameDay(task.dueDate, _selectedDate))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  _calendarMonth = DateTime(
                    _calendarMonth.year,
                    _calendarMonth.month - 1,
                  );
                });
              },
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                '${_monthName(_calendarMonth.month)} ${_calendarMonth.year}',
                textAlign: TextAlign.center,
                style:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _calendarMonth = DateTime(
                    _calendarMonth.year,
                    _calendarMonth.month + 1,
                  );
                });
              },
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
              .map(
                (day) => Expanded(
              child: Center(
                child: Text(
                  day,
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
              .toList(),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: List.generate(rowCount, (row) {
              return Row(
                children: List.generate(7, (column) {
                  final dayNumber = row * 7 + column - firstWeekday + 2;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 47));
                  }

                  final date = DateTime(
                    _calendarMonth.year,
                    _calendarMonth.month,
                    dayNumber,
                  );
                  final hasTasks =
                  _myTasks.any((task) => sameDay(task.dueDate, date));
                  final selected = sameDay(date, _selectedDate);
                  final today = sameDay(date, DateTime.now());

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        height: 47,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: selected
                              ? primaryColor
                              : today
                              ? primaryColor.withOpacity(0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                color: selected ? Colors.white : null,
                                fontWeight: selected || today
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              height: 5,
                              width: 5,
                              decoration: BoxDecoration(
                                color: hasTasks
                                    ? (selected
                                    ? Colors.white
                                    : primaryColor)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            }),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Tasks for ${formatDate(_selectedDate)}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (selectedTasks.isEmpty)
          const _EmptyState(
            icon: Icons.event_note_rounded,
            title: 'Nothing scheduled',
            message: 'There are no tasks due on this date.',
          )
        else
          ...selectedTasks.map(
                (task) => TaskCard(
              task: task,
              onToggle: (value) => _toggleTask(task, value),
              onEdit: () => _addTask(task: task),
              onDelete: () => _deleteTask(task),
            ),
          ),
      ],
    );
  }

  Widget _buildProfile() {
    final user = registeredUsers[widget.userEmail] ?? {};
    final initials = _currentUserName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF60A5FA), primaryColor],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 39,
                backgroundColor: Colors.white,
                child: Text(
                  initials.isEmpty ? 'S' : initials,
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              Text(
                _currentUserName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.userEmail,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                ),
                onPressed: () => _editProfile(user),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit profile'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Your activity',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Total tasks',
                value: '${_myTasks.length}',
                icon: Icons.assignment_outlined,
                color: primaryColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: 'Completed',
                value: '$_completedCount',
                icon: Icons.task_alt_rounded,
                color: const Color(0xFF159B74),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Preferences',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: studyFlowThemeMode,
          builder: (context, mode, child) {
            final isDark = mode == ThemeMode.dark;
            return SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Dark mode'),
              subtitle: const Text('Change the app appearance'),
              value: isDark,
              activeColor: primaryColor,
              onChanged: (value) async {
                studyFlowThemeMode.value =
                value ? ThemeMode.dark : ThemeMode.light;
                await AppStorage.saveTheme(value);
              },
            );
          },
        ),
        ValueListenableBuilder<bool>(
          valueListenable: notificationsEnabled,
          builder: (context, enabled, child) {
            return SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Task reminders'),
              subtitle: const Text('Reminder preference for your tasks'),
              value: enabled,
              activeColor: primaryColor,
              onChanged: (value) async {
                notificationsEnabled.value = value;
                await AppStorage.saveNotifications(value);
              },
            );
          },
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline_rounded),
          title: const Text('About StudyFlow'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _showInfo(
            'About StudyFlow',
            'StudyFlow helps students organize tasks, set priorities, '
                'manage deadlines, and review their progress.',
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.help_outline_rounded),
          title: const Text('Help & Support'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _showInfo(
            'Help & Support',
            'Create tasks with the Add Task button. Tap the edit icon on a '
                'task to update it, or use the checkbox to mark it complete.',
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.logout_rounded, color: Colors.red),
          title: const Text('Log out', style: TextStyle(color: Colors.red)),
          onTap: _logout,
        ),
      ],
    );
  }

  Future<void> _editProfile(Map<String, String> user) async {
    final firstName = TextEditingController(text: user['firstName'] ?? '');
    final secondName = TextEditingController(text: user['secondName'] ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: firstName,
              decoration: const InputDecoration(labelText: 'First name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: secondName,
              decoration: const InputDecoration(labelText: 'Second name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true) {
      user['firstName'] = firstName.text.trim();
      user['secondName'] = secondName.text.trim();
      _currentUserName = '${firstName.text.trim()} ${secondName.text.trim()}'.trim();
      await AppStorage.saveUsers();
      if (mounted) setState(() {});
    }
    firstName.dispose();
    secondName.dispose();
  }

  String _monthName(int month) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[month - 1];
  }
}

class TaskDialog extends StatefulWidget {
  const TaskDialog({super.key, this.task, required this.ownerEmail});

  final StudyTask? task;
  final String ownerEmail;

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _subjectController;
  late DateTime _dueDate;
  late String _priority;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _subjectController =
        TextEditingController(text: widget.task?.subject ?? '');
    _dueDate = widget.task?.dueDate ?? DateTime.now();
    _priority = widget.task?.priority ?? 'Medium';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final task = StudyTask(
      id: widget.task?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      subject: _subjectController.text.trim().isEmpty
          ? 'General'
          : _subjectController.text.trim(),
      priority: _priority,
      dueDate: _dueDate,
      ownerEmail: widget.task?.ownerEmail ?? widget.ownerEmail,
      isCompleted: widget.task?.isCompleted ?? false,
    );
    Navigator.pop(context, task);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.task == null ? 'Add new task' : 'Edit task'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Task title',
                  hintText: 'e.g. Complete Flutter assignment',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a task title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 13),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  hintText: 'e.g. Mobile App Development',
                ),
              ),
              const SizedBox(height: 13),
              DropdownButtonFormField<String>(
                value: _priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: ['High', 'Medium', 'Low']
                    .map((value) => DropdownMenuItem(
                  value: value,
                  child: Text(value),
                ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _priority = value);
                },
              ),
              const SizedBox(height: 13),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Due date',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatDate(_dueDate)),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.task == null ? 'Add Task' : 'Save Changes'),
        ),
      ],
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final StudyTask task;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color get _priorityColor {
    switch (task.priority) {
      case 'High':
        return const Color(0xFFE05B62);
      case 'Low':
        return const Color(0xFF159B74);
      default:
        return const Color(0xFFE59B2F);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOverdue = !task.isCompleted &&
        task.dueDate.isBefore(DateTime.now()) &&
        !sameDay(task.dueDate, DateTime.now());

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(
          color: Theme.of(context).dividerColor.withOpacity(0.12),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 7, 9),
        child: Row(
          children: [
            Checkbox(
              value: task.isCompleted,
              activeColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              onChanged: onToggle,
            ),
            Expanded(
              child: InkWell(
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? Theme.of(context).hintColor
                              : null,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${task.subject} • ${formatDate(task.dueDate)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        children: [
                          _SmallTag(
                            text: task.priority,
                            color: _priorityColor,
                          ),
                          if (isOverdue)
                            const _SmallTag(
                              text: 'Overdue',
                              color: Color(0xFFE05B62),
                            ),
                          if (task.isCompleted)
                            const _SmallTag(
                              text: 'Completed',
                              color: Color(0xFF159B74),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 9),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red, size: 18),
                      SizedBox(width: 9),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 39,
            width: 39,
            decoration: BoxDecoration(
              color: color.withOpacity(0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 15),
      child: Column(
        children: [
          Icon(icon, size: 45, color: primaryColor.withOpacity(0.65)),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).hintColor,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
