part of 'package:student_task_manager/main.dart';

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
  String _taskFilter = 'All';
  String _searchQuery = '';
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _currentUserName = widget.userName;
  }

  List<StudyTask> get _myTasks => allTasks
      .where(
        (task) =>
    task.ownerEmail == widget.userEmail || task.ownerEmail.isEmpty,
  )
      .toList();

  int get _completedCount => _myTasks.where((task) => task.isCompleted).length;

  int get _pendingCount => _myTasks.where((task) => !task.isCompleted).length;

  int get _overdueCount => _myTasks
      .where(
        (task) =>
    !task.isCompleted &&
        task.dueDate.isBefore(DateTime.now()) &&
        !sameDay(task.dueDate, DateTime.now()),
  )
      .length;

  double get _progress =>
      _myTasks.isEmpty ? 0 : _completedCount / _myTasks.length;

  Future<void> _saveAndRefresh() async {
    await AppStorage.loadTasks();
    if (mounted) setState(() {});
  }

  void _showTaskError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not save task: $error')),
    );
  }

  Future<void> _addTask({StudyTask? task}) async {
    final result = await showDialog<StudyTask>(
      context: context,
      builder: (_) => TaskDialog(task: task, ownerEmail: widget.userEmail),
    );
    if (result == null) return;

    try {
      await AppStorage.upsertTask(result);
      if (!mounted) return;
      setState(() {
        if (task == null) {
          allTasks.add(result);
        } else {
          final index = allTasks.indexWhere((item) => item.id == task.id);
          if (index != -1) allTasks[index] = result;
        }
      });
    } catch (error) {
      _showTaskError(error);
    }
  }

  Future<void> _deleteTask(StudyTask task) async {
    try {
      await AppStorage.deleteTask(task.id);
      if (!mounted) return;
      setState(() => allTasks.removeWhere((item) => item.id == task.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task deleted')),
      );
    } catch (error) {
      _showTaskError(error);
    }
  }

  Future<void> _toggleTask(StudyTask task, bool? value) async {
    final completed = value ?? false;
    final completedAt = completed ? DateTime.now() : null;
    final changed = StudyTask(
      id: task.id,
      title: task.title,
      subject: task.subject,
      priority: task.priority,
      dueDate: task.dueDate,
      ownerEmail: task.ownerEmail,
      isCompleted: completed,
      completedAt: completedAt,
    );
    try {
      await AppStorage.upsertTask(changed);
      if (!mounted) return;
      setState(() {
        task.isCompleted = completed;
        task.completedAt = completedAt;
      });
    } catch (error) {
      _showTaskError(error);
    }
  }

  List<StudyTask> get _filteredTasks {
    final result = _myTasks.where((task) {
      final matchesSearch =
          task.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              task.subject.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesFilter =
          _taskFilter == 'All' ||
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
      try {
        await Supabase.instance.client.auth.signOut();
        AppStorage.clearUserData();
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const WelcomePage()),
              (route) => false,
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Log out failed: $error')),
        );
      }
    }
  }

  void _openAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AnalyticsPage(tasks: _myTasks)),
    );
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

  void _showNotifications() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = today.add(const Duration(days: 7));

    final overdueTasks = notificationsEnabled.value
        ? _myTasks.where((task) {
      final due = DateTime(
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
      );
      return !task.isCompleted && due.isBefore(today);
    }).toList()
        : <StudyTask>[];

    final upcomingTasks = notificationsEnabled.value
        ? _myTasks.where((task) {
      final due = DateTime(
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
      );
      return !task.isCompleted &&
          !due.isBefore(today) &&
          !due.isAfter(weekEnd);
    }).toList()
        : <StudyTask>[];

    final completedTasks = _myTasks.where((task) {
      return task.isCompleted &&
          task.completedAt != null &&
          task.completedAt!.isAfter(now.subtract(const Duration(days: 7)));
    }).toList();

    final notificationCount =
        overdueTasks.length + upcomingTasks.length + completedTasks.length;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Expanded(child: Text('Notifications')),
              if (notificationCount > 0)
                CircleAvatar(
                  radius: 14,
                  backgroundColor: primaryColor,
                  child: Text(
                    '$notificationCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: notificationCount == 0
                  ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 48,
                    color: Theme.of(context).hintColor,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'You are all caught up!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    notificationsEnabled.value
                        ? 'There are no new task notifications.'
                        : 'Task reminders are currently disabled.',
                    textAlign: TextAlign.center,
                  ),
                ],
              )
                  : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (overdueTasks.isNotEmpty) ...[
                      _notificationSection(
                        'Overdue Tasks',
                        Icons.warning_amber_rounded,
                        Colors.red,
                      ),
                      ...overdueTasks.map(
                            (task) => _notificationTile(
                          task.title,
                          'Deadline passed: ${formatDate(task.dueDate)}',
                          Icons.error_outline_rounded,
                          Colors.red,
                          dialogContext,
                        ),
                      ),
                    ],
                    if (upcomingTasks.isNotEmpty) ...[
                      _notificationSection(
                        'Upcoming Deadlines',
                        Icons.calendar_month_rounded,
                        Colors.orange,
                      ),
                      ...upcomingTasks.map(
                            (task) => _notificationTile(
                          task.title,
                          'Due: ${formatDate(task.dueDate)}',
                          Icons.schedule_rounded,
                          Colors.orange,
                          dialogContext,
                        ),
                      ),
                    ],
                    if (completedTasks.isNotEmpty) ...[
                      _notificationSection(
                        'Recently Completed',
                        Icons.check_circle_rounded,
                        Colors.green,
                      ),
                      ...completedTasks.map(
                            (task) => _notificationTile(
                          task.title,
                          'Completed successfully',
                          Icons.task_alt_rounded,
                          Colors.green,
                          dialogContext,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _notificationSection(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _notificationTile(
      String title,
      String message,
      IconData icon,
      Color color,
      BuildContext dialogContext,
      ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(message),
      onTap: () {
        Navigator.pop(dialogContext);
        setState(() => _selectedIndex = 1);
      },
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
        title: Text(_sectionTitle),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: _showNotifications,
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: IndexedStack(index: _selectedIndex, children: pages),
      floatingActionButton: _selectedIndex == 0 || _selectedIndex == 1
          ? FloatingActionButton.extended(
        onPressed: () => _addTask(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task'),
      )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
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
    final firstLetter = _currentUserName.isEmpty
        ? 'S'
        : _currentUserName[0].toUpperCase();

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
            ListTile(
              leading: const Icon(Icons.insights_rounded, color: primaryColor),
              title: const Text('Study Analytics'),
              onTap: () {
                Navigator.pop(context);
                _openAnalytics();
              },
            ),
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
              title: const Text('Log out', style: TextStyle(color: Colors.red)),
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
    final upcoming = _myTasks.where((task) => !task.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final greetingName = _currentUserName.trim().isEmpty
        ? 'Student'
        : _currentUserName.split(' ').first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
      children: [
        Text(
          'Hello, $greetingName 👋',
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Ready to make today productive?',
          style: TextStyle(color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Theme.of(context).dividerColor.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.auto_graph_rounded,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your study insights',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'See your progress and weekly activity',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _openAnalytics,
                style: IconButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 19),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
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
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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
          ...upcoming
              .take(3)
              .map(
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
    final daysInMonth = DateUtils.getDaysInMonth(
      _calendarMonth.year,
      _calendarMonth.month,
    );
    final firstWeekday = DateTime(
      _calendarMonth.year,
      _calendarMonth.month,
      1,
    ).weekday;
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
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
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

                  final hasTasks = _myTasks.any(
                        (task) => sameDay(task.dueDate, date),
                  );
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
                                    ? (selected ? Colors.white : primaryColor)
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
    final user = registeredUsers[widget.userEmail] ?? <String, String>{};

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
                studyFlowThemeMode.value = value
                    ? ThemeMode.dark
                    : ThemeMode.light;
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
      final previousFirstName = user['firstName'];
      final previousSecondName = user['secondName'];
      user['firstName'] = firstName.text.trim();
      user['secondName'] = secondName.text.trim();

      try {
        await AppStorage.saveUsers();
        if (mounted) {
          setState(() {
            _currentUserName =
                '${firstName.text.trim()} ${secondName.text.trim()}'.trim();
          });
        }
      } catch (error) {
        if (previousFirstName == null) {
          user.remove('firstName');
        } else {
          user['firstName'] = previousFirstName;
        }
        if (previousSecondName == null) {
          user.remove('secondName');
        } else {
          user['secondName'] = previousSecondName;
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Profile update failed: $error')),
          );
        }
      }
    }

    firstName.dispose();
    secondName.dispose();
  }

  String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return names[month - 1];
  }
}
