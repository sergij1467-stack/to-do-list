import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => AchievementProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

// ==================== МОДЕЛІ ====================

enum TaskPriority { low, medium, high }

extension TaskPriorityExtension on TaskPriority {
  Color get color {
    switch (this) {
      case TaskPriority.low:
        return Colors.green;
      case TaskPriority.medium:
        return Colors.orange;
      case TaskPriority.high:
        return Colors.red;
    }
  }

  IconData get icon {
    switch (this) {
      case TaskPriority.low:
        return Icons.arrow_downward;
      case TaskPriority.medium:
        return Icons.remove;
      case TaskPriority.high:
        return Icons.arrow_upward;
    }
  }

  String get name {
    switch (this) {
      case TaskPriority.low:
        return AppLocalizations.current.priorityLow;
      case TaskPriority.medium:
        return AppLocalizations.current.priorityMedium;
      case TaskPriority.high:
        return AppLocalizations.current.priorityHigh;
    }
  }
}

class TodoItem {
  final String id;
  String title;
  bool isDone;
  DateTime? dueDate;
  TaskPriority priority;
  final DateTime createdAt;

  TodoItem({
    required this.id,
    required this.title,
    this.isDone = false,
    this.dueDate,
    this.priority = TaskPriority.medium,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'isDone': isDone,
    'dueDate': dueDate?.toIso8601String(),
    'priority': priority.index,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    return TodoItem(
      id: json['id'],
      title: json['title'],
      isDone: json['isDone'],
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
      priority: TaskPriority.values[json['priority'] ?? 1],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

enum Filter { all, active, completed }
enum SortOption { defaultSort, byDate, byPriority }

// ==================== ЛОКАЛІЗАЦІЯ ====================

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static AppLocalizations? _current;
  static AppLocalizations get current => _current!;

  Map<String, String> _localizedStrings = {};

  Future<bool> load() async {
    String jsonString = locale.languageCode == 'uk'
        ? '''
{
  "appTitle": "AI To-Do",
  "addTask": "Додати",
  "editTask": "Редагувати",
  "cancel": "Скасувати",
  "save": "Зберегти",
  "delete": "Видалити",
  "undo": "Відмінити",
  "taskDeleted": "Завдання видалено",
  "clearCompleted": "Очистити виконані",
  "clearConfirm": "Всі виконані завдання будуть видалені.",
  "confirm": "Підтвердити",
  "progress": "Прогрес",
  "all": "Всі",
  "active": "Активні",
  "completed": "Виконані",
  "noTasks": "Поки що немає задач 😴\\nДодай першу!",
  "noActive": "Немає активних задач ✅",
  "noCompleted": "Немає виконаних задач 🎯",
  "newTask": "Нове завдання",
  "titleHint": "Назва",
  "setDueDate": "Встановити термін",
  "dueDate": "Термін",
  "priority": "Пріоритет",
  "priorityLow": "Низький",
  "priorityMedium": "Середній",
  "priorityHigh": "Високий",
  "settings": "Налаштування",
  "darkMode": "Темна тема",
  "language": "Мова",
  "notifications": "Сповіщення",
  "dailyReminder": "Щоденне нагадування",
  "reminderTime": "Час нагадування",
  "enable": "Увімкнути",
  "analytics": "Аналітика",
  "totalTasks": "Всього завдань",
  "completedTasks": "Виконано",
  "completionRate": "Рівень виконання",
  "byPriority": "За пріоритетом",
  "achievements": "Досягнення",
  "firstTask": "Перший крок",
  "firstTaskDesc": "Виконати перше завдання",
  "fiveTasks": "Продуктивний",
  "fiveTasksDesc": "Виконати 5 завдань",
  "streak3": "Серія 3 дні",
  "streak3Desc": "Виконувати завдання 3 дні поспіль",
  "achievementUnlocked": "Досягнення відкрито!",
  "ok": "Гаразд",
  "currentStreak": "Поточна серія",
  "maxStreak": "Максимальна серія",
  "sortBy": "Сортувати за",
  "defaultSort": "За замовчуванням",
  "byDate": "За датою",
  "byPriority": "За пріоритетом"
}
'''
        : '''
{
  "appTitle": "AI To-Do",
  "addTask": "Add",
  "editTask": "Edit",
  "cancel": "Cancel",
  "save": "Save",
  "delete": "Delete",
  "undo": "Undo",
  "taskDeleted": "Task deleted",
  "clearCompleted": "Clear completed",
  "clearConfirm": "All completed tasks will be deleted.",
  "confirm": "Confirm",
  "progress": "Progress",
  "all": "All",
  "active": "Active",
  "completed": "Completed",
  "noTasks": "No tasks yet 😴\\nAdd your first!",
  "noActive": "No active tasks ✅",
  "noCompleted": "No completed tasks 🎯",
  "newTask": "New task",
  "titleHint": "Title",
  "setDueDate": "Set due date",
  "dueDate": "Due date",
  "priority": "Priority",
  "priorityLow": "Low",
  "priorityMedium": "Medium",
  "priorityHigh": "High",
  "settings": "Settings",
  "darkMode": "Dark mode",
  "language": "Language",
  "notifications": "Notifications",
  "dailyReminder": "Daily reminder",
  "reminderTime": "Reminder time",
  "enable": "Enable",
  "analytics": "Analytics",
  "totalTasks": "Total tasks",
  "completedTasks": "Completed",
  "completionRate": "Completion rate",
  "byPriority": "By priority",
  "achievements": "Achievements",
  "firstTask": "First step",
  "firstTaskDesc": "Complete your first task",
  "fiveTasks": "Productive",
  "fiveTasksDesc": "Complete 5 tasks",
  "streak3": "3-day streak",
  "streak3Desc": "Complete tasks 3 days in a row",
  "achievementUnlocked": "Achievement unlocked!",
  "ok": "OK",
  "currentStreak": "Current streak",
  "maxStreak": "Max streak",
  "sortBy": "Sort by",
  "defaultSort": "Default",
  "byDate": "By date",
  "byPriority": "By priority"
}
''';
    Map<String, dynamic> jsonMap = jsonDecode(jsonString);
    _localizedStrings = jsonMap.map((key, value) => MapEntry(key, value.toString()));
    _current = this;
    return true;
  }

  String translate(String key) => _localizedStrings[key] ?? key;

  String get appTitle => translate('appTitle');
  String get addTask => translate('addTask');
  String get editTask => translate('editTask');
  String get cancel => translate('cancel');
  String get save => translate('save');
  String get delete => translate('delete');
  String get undo => translate('undo');
  String get taskDeleted => translate('taskDeleted');
  String get clearCompleted => translate('clearCompleted');
  String get clearConfirm => translate('clearConfirm');
  String get confirm => translate('confirm');
  String get progress => translate('progress');
  String get all => translate('all');
  String get active => translate('active');
  String get completed => translate('completed');
  String get noTasks => translate('noTasks');
  String get noActive => translate('noActive');
  String get noCompleted => translate('noCompleted');
  String get newTask => translate('newTask');
  String get titleHint => translate('titleHint');
  String get setDueDate => translate('setDueDate');
  String get dueDate => translate('dueDate');
  String get priority => translate('priority');
  String get priorityLow => translate('priorityLow');
  String get priorityMedium => translate('priorityMedium');
  String get priorityHigh => translate('priorityHigh');
  String get settings => translate('settings');
  String get darkMode => translate('darkMode');
  String get language => translate('language');
  String get notifications => translate('notifications');
  String get dailyReminder => translate('dailyReminder');
  String get reminderTime => translate('reminderTime');
  String get enable => translate('enable');
  String get analytics => translate('analytics');
  String get totalTasks => translate('totalTasks');
  String get completedTasks => translate('completedTasks');
  String get completionRate => translate('completionRate');
  String get byPriority => translate('byPriority');
  String get achievements => translate('achievements');
  String get firstTask => translate('firstTask');
  String get firstTaskDesc => translate('firstTaskDesc');
  String get fiveTasks => translate('fiveTasks');
  String get fiveTasksDesc => translate('fiveTasksDesc');
  String get streak3 => translate('streak3');
  String get streak3Desc => translate('streak3Desc');
  String get achievementUnlocked => translate('achievementUnlocked');
  String get ok => translate('ok');
  String get currentStreak => translate('currentStreak');
  String get maxStreak => translate('maxStreak');
  String get sortBy => translate('sortBy');
  String get defaultSort => translate('defaultSort');
  String get byDate => translate('byDate');
  String get byPrioritySort => translate('byPriority');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'uk'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) => false;
}

// ==================== ПРОВАЙДЕРИ ====================

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt('themeMode') ?? 2;
    _themeMode = ThemeMode.values[index];
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
    notifyListeners();
  }
}

class SettingsProvider extends ChangeNotifier {
  Locale _locale = const Locale('uk');
  bool _notificationsEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);

  Locale get locale => _locale;
  bool get notificationsEnabled => _notificationsEnabled;
  TimeOfDay get reminderTime => _reminderTime;

  SettingsProvider() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language') ?? 'uk';
    _locale = Locale(langCode);
    _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? false;
    final hour = prefs.getInt('reminderHour') ?? 9;
    final minute = prefs.getInt('reminderMinute') ?? 0;
    _reminderTime = TimeOfDay(hour: hour, minute: minute);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', locale.languageCode);
    notifyListeners();
    if (_notificationsEnabled) {
      NotificationService.scheduleDailyReminder(_reminderTime);
    }
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    if (value) {
      await NotificationService.initialize();
      NotificationService.scheduleDailyReminder(_reminderTime);
    } else {
      NotificationService.cancelAll();
    }
    notifyListeners();
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderTime = time;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminderHour', time.hour);
    await prefs.setInt('reminderMinute', time.minute);
    if (_notificationsEnabled) {
      NotificationService.scheduleDailyReminder(time);
    }
    notifyListeners();
  }
}

class AchievementProvider extends ChangeNotifier {
  static const String _keyFirstTask = 'achievement_first_task';
  static const String _keyTasksCompleted = 'tasks_completed_count';
  static const String _keyLastActiveDate = 'last_active_date';
  static const String _keyCurrentStreak = 'current_streak';
  static const String _keyMaxStreak = 'max_streak';
  static const String _keyFiveTasks = 'achievement_five_tasks';
  static const String _keyStreak3 = 'achievement_streak_3';

  bool _firstTaskDone = false;
  int _tasksCompleted = 0;
  DateTime? _lastActiveDate;
  int _currentStreak = 0;
  int _maxStreak = 0;
  bool _fiveTasksDone = false;
  bool _streak3Done = false;

  bool get firstTaskDone => _firstTaskDone;
  int get tasksCompleted => _tasksCompleted;
  int get currentStreak => _currentStreak;
  int get maxStreak => _maxStreak;
  bool get fiveTasksDone => _fiveTasksDone;
  bool get streak3Done => _streak3Done;

  AchievementProvider() {
    loadAchievements();
  }

  Future<void> loadAchievements() async {
    final prefs = await SharedPreferences.getInstance();
    _firstTaskDone = prefs.getBool(_keyFirstTask) ?? false;
    _tasksCompleted = prefs.getInt(_keyTasksCompleted) ?? 0;
    _fiveTasksDone = prefs.getBool(_keyFiveTasks) ?? false;
    _streak3Done = prefs.getBool(_keyStreak3) ?? false;
    _currentStreak = prefs.getInt(_keyCurrentStreak) ?? 0;
    _maxStreak = prefs.getInt(_keyMaxStreak) ?? 0;
    final lastActiveString = prefs.getString(_keyLastActiveDate);
    if (lastActiveString != null) {
      _lastActiveDate = DateTime.parse(lastActiveString);
    }
    notifyListeners();
  }

  Future<void> updateStreak(DateTime today) async {
    final prefs = await SharedPreferences.getInstance();
    if (_lastActiveDate == null) {
      _currentStreak = 1;
    } else {
      final difference = today.difference(_lastActiveDate!).inDays;
      if (difference == 1) {
        _currentStreak += 1;
      } else if (difference > 1) {
        _currentStreak = 1;
      }
    }
    if (_currentStreak > _maxStreak) {
      _maxStreak = _currentStreak;
    }
    _lastActiveDate = today;
    await prefs.setString(_keyLastActiveDate, today.toIso8601String());
    await prefs.setInt(_keyCurrentStreak, _currentStreak);
    await prefs.setInt(_keyMaxStreak, _maxStreak);

    if (!_streak3Done && _currentStreak >= 3) {
      _streak3Done = true;
      await prefs.setBool(_keyStreak3, true);
      _showAchievementNotification(AppLocalizations.current.streak3);
    }
    notifyListeners();
  }

  Future<void> onTaskCompleted(bool isDone) async {
    final prefs = await SharedPreferences.getInstance();
    if (isDone) {
      _tasksCompleted += 1;
      await prefs.setInt(_keyTasksCompleted, _tasksCompleted);

      if (!_firstTaskDone && _tasksCompleted >= 1) {
        _firstTaskDone = true;
        await prefs.setBool(_keyFirstTask, true);
        _showAchievementNotification(AppLocalizations.current.firstTask);
      }

      if (!_fiveTasksDone && _tasksCompleted >= 5) {
        _fiveTasksDone = true;
        await prefs.setBool(_keyFiveTasks, true);
        _showAchievementNotification(AppLocalizations.current.fiveTasks);
      }
    }
    notifyListeners();
  }

  void _showAchievementNotification(String name) {
    if (navigatorKey.currentContext != null) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.current.achievementUnlocked}: $name'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

// ==================== СЛУЖБА СПОВІЩЕНЬ ====================

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
  FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    final DarwinInitializationSettings iosSettings =
    DarwinInitializationSettings();
    final InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _notificationsPlugin.initialize(settings);
  }

  static Future<void> scheduleDailyReminder(TimeOfDay time) async {
    await cancelAll();
    final now = DateTime.now();
    final scheduledDate = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    final scheduledTime = scheduledDate.isBefore(now)
        ? scheduledDate.add(const Duration(days: 1))
        : scheduledDate;

    await _notificationsPlugin.zonedSchedule(
      0,
      'AI To-Do',
      AppLocalizations.current.dailyReminder,
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminder',
          channelDescription: 'Щоденне нагадування про завдання',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exact,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelAll() async {
    await _notificationsPlugin.cancelAll();
  }
}

// ==================== ЕКРАНИ ====================

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Сплаш-екран
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Через 2 секунди переходимо на головний екран
    Timer(const Duration(seconds: 2), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TodoPage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.deepPurple, Colors.purpleAccent],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Логотип (можна замінити на власне зображення)
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.task_alt,
                  size: 80,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'To-Do',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final List<TodoItem> tasks = [];
  Filter _currentFilter = Filter.all;
  SortOption _currentSort = SortOption.defaultSort;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  Future<void> loadTasks() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('tasks');
    if (data != null) {
      final List decoded = jsonDecode(data);
      setState(() {
        tasks.clear();
        tasks.addAll(decoded.map((e) => TodoItem.fromJson(e)).toList());
        _applySort();
      });
    }
    setState(() => _isLoading = false);
  }

  Future<void> saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(tasks.map((e) => e.toJson()).toList());
    await prefs.setString('tasks', encoded);
  }

  void _applySort() {
    switch (_currentSort) {
      case SortOption.defaultSort:
        tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortOption.byDate:
        tasks.sort((a, b) {
          // Якщо обидва мають дату, сортуємо за датою (раніші - перші)
          if (a.dueDate != null && b.dueDate != null) {
            return a.dueDate!.compareTo(b.dueDate!);
          } else if (a.dueDate != null) {
            return -1; // a має дату, b - ні, a раніше
          } else if (b.dueDate != null) {
            return 1; // b має дату, a - ні
          } else {
            return b.createdAt.compareTo(a.createdAt);
          }
        });
        break;
      case SortOption.byPriority:
        tasks.sort((a, b) {
          // Пріоритет: high > medium > low
          int priorityValue(TaskPriority p) {
            switch (p) {
              case TaskPriority.high:
                return 2;
              case TaskPriority.medium:
                return 1;
              case TaskPriority.low:
                return 0;
            }
          }
          return priorityValue(b.priority).compareTo(priorityValue(a.priority));
        });
        break;
    }
  }

  List<TodoItem> get filteredTasks {
    final filtered = tasks.where((task) {
      switch (_currentFilter) {
        case Filter.all:
          return true;
        case Filter.active:
          return !task.isDone;
        case Filter.completed:
          return task.isDone;
      }
    }).toList();
    // Сортування вже застосоване до всього списку, але для фільтрованого треба відсортувати так само
    // Можна просто повернути filtered, але воно буде в тому ж порядку, що й tasks, оскільки tasks уже відсортовано.
    // Проте якщо ми фільтруємо, то порядок зберігається, тому додаткове сортування не потрібне.
    return filtered;
  }

  double get completionPercentage {
    if (tasks.isEmpty) return 0;
    return tasks.where((t) => t.isDone).length / tasks.length;
  }

  void _addTask(TodoItem task) {
    setState(() {
      tasks.add(task);
      _applySort();
    });
    saveTasks();
    HapticFeedback.lightImpact();
    _updateStreakIfNeeded();
  }

  void _updateTask(TodoItem updatedTask) {
    setState(() {
      final index = tasks.indexWhere((t) => t.id == updatedTask.id);
      if (index != -1) {
        final wasDone = tasks[index].isDone;
        tasks[index] = updatedTask;
        _applySort();
        if (!wasDone && updatedTask.isDone) {
          Provider.of<AchievementProvider>(context, listen: false).onTaskCompleted(true);
          _updateStreakIfNeeded();
        }
      }
    });
    saveTasks();
  }

  void _deleteTask(TodoItem task) {
    setState(() {
      tasks.removeWhere((t) => t.id == task.id);
    });
    saveTasks();
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).taskDeleted),
        action: SnackBarAction(
          label: AppLocalizations.of(context).undo,
          onPressed: () {
            setState(() {
              tasks.add(task);
              _applySort();
            });
            saveTasks();
            HapticFeedback.lightImpact();
          },
        ),
      ),
    );
  }

  void _clearCompleted() {
    setState(() {
      tasks.removeWhere((t) => t.isDone);
    });
    saveTasks();
    HapticFeedback.heavyImpact();
  }

  void _toggleTask(TodoItem task) {
    final wasDone = task.isDone;
    setState(() {
      task.isDone = !task.isDone;
    });
    saveTasks();
    HapticFeedback.selectionClick();
    if (!wasDone && task.isDone) {
      Provider.of<AchievementProvider>(context, listen: false).onTaskCompleted(true);
      _updateStreakIfNeeded();
    }
  }

  void _updateStreakIfNeeded() {
    final today = DateTime.now();
    final hasCompletedToday = tasks.any((t) => t.isDone &&
        t.createdAt.year == today.year &&
        t.createdAt.month == today.month &&
        t.createdAt.day == today.day);
    if (hasCompletedToday) {
      Provider.of<AchievementProvider>(context, listen: false).updateStreak(today);
    }
  }

  void _showTaskBottomSheet({TodoItem? existingTask}) {
    final isEditing = existingTask != null;
    final titleController = TextEditingController(text: existingTask?.title ?? '');
    DateTime? selectedDate = existingTask?.dueDate;
    TaskPriority selectedPriority = existingTask?.priority ?? TaskPriority.medium;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEditing ? AppLocalizations.of(context).editTask : AppLocalizations.of(context).newTask,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).titleHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(selectedDate == null
                        ? AppLocalizations.of(context).setDueDate
                        : '${AppLocalizations.of(context).dueDate}: ${DateFormat.yMMMd().add_jm().format(selectedDate!)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedDate != null)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setSheetState(() {
                                selectedDate = null;
                              });
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) {
                              DateTime newSelectedDate;
                              if (selectedDate == null) {
                                newSelectedDate = DateTime(date.year, date.month, date.day, 12, 0);
                              } else {
                                newSelectedDate = DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                  selectedDate!.hour,
                                  selectedDate!.minute,
                                );
                              }
                              final time = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay.fromDateTime(newSelectedDate),
                              );
                              if (time != null) {
                                newSelectedDate = DateTime(
                                  newSelectedDate.year,
                                  newSelectedDate.month,
                                  newSelectedDate.day,
                                  time.hour,
                                  time.minute,
                                );
                              }
                              setSheetState(() {
                                selectedDate = newSelectedDate;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(AppLocalizations.of(context).priority, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: TaskPriority.values.map((priority) {
                      return ChoiceChip(
                        label: Text(priority.name),
                        selected: selectedPriority == priority,
                        onSelected: (selected) {
                          if (selected) {
                            setSheetState(() {
                              selectedPriority = priority;
                            });
                          }
                        },
                        avatar: Icon(priority.icon, size: 18),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(AppLocalizations.of(context).cancel),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (titleController.text.trim().isEmpty) return;
                          final newTask = TodoItem(
                            id: isEditing ? existingTask!.id : DateTime.now().millisecondsSinceEpoch.toString() + Random().nextInt(10000).toString(),
                            title: titleController.text.trim(),
                            isDone: existingTask?.isDone ?? false,
                            dueDate: selectedDate,
                            priority: selectedPriority,
                            createdAt: existingTask?.createdAt ?? DateTime.now(),
                          );
                          if (isEditing) {
                            _updateTask(newTask);
                          } else {
                            _addTask(newTask);
                          }
                          Navigator.pop(context);
                        },
                        child: Text(isEditing ? AppLocalizations.of(context).save : AppLocalizations.of(context).addTask),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.appTitle),
        centerTitle: true,
        actions: [
          // Кнопка сортування
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort),
            tooltip: localizations.sortBy,
            initialValue: _currentSort,
            onSelected: (SortOption option) {
              setState(() {
                _currentSort = option;
                _applySort();
              });
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<SortOption>>[
              PopupMenuItem<SortOption>(
                value: SortOption.defaultSort,
                child: Text(localizations.defaultSort),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.byDate,
                child: Text(localizations.byDate),
              ),
              PopupMenuItem<SortOption>(
                value: SortOption.byPriority,
                child: Text(localizations.byPrioritySort),
              ),
            ],
          ),
          if (tasks.any((t) => t.isDone))
            IconButton(
              icon: const Icon(Icons.clean_hands),
              tooltip: localizations.clearCompleted,
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(localizations.clearCompleted),
                    content: Text(localizations.clearConfirm),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(localizations.cancel),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          _clearCompleted();
                          Navigator.pop(ctx);
                        },
                        child: Text(localizations.confirm),
                      ),
                    ],
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AnalyticsScreen(tasks: tasks)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.emoji_events),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AchievementsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadTasks,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${localizations.progress}: ${(completionPercentage * 100).toStringAsFixed(0)}%'),
                      Text('${tasks.where((t) => t.isDone).length}/${tasks.length}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: completionPercentage,
                    backgroundColor: Colors.grey[300],
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text(localizations.all),
                    selected: _currentFilter == Filter.all,
                    onSelected: (selected) => setState(() => _currentFilter = Filter.all),
                  ),
                  FilterChip(
                    label: Text(localizations.active),
                    selected: _currentFilter == Filter.active,
                    onSelected: (selected) => setState(() => _currentFilter = Filter.active),
                  ),
                  FilterChip(
                    label: Text(localizations.completed),
                    selected: _currentFilter == Filter.completed,
                    onSelected: (selected) => setState(() => _currentFilter = Filter.completed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filteredTasks.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.task_alt,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _currentFilter == Filter.all
                          ? localizations.noTasks
                          : _currentFilter == Filter.active
                          ? localizations.noActive
                          : localizations.noCompleted,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filteredTasks.length,
                itemBuilder: (context, index) {
                  final task = filteredTasks[index];
                  // Перевірка на простроченість
                  bool isOverdue = false;
                  if (task.dueDate != null && !task.isDone) {
                    isOverdue = task.dueDate!.isBefore(DateTime.now());
                  }
                  return Dismissible(
                    key: Key(task.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      color: Colors.red,
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _deleteTask(task),
                    child: GestureDetector(
                      onTap: () => _showTaskBottomSheet(existingTask: task),
                      child: Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isOverdue
                              ? BorderSide(color: Colors.red, width: 2)
                              : BorderSide.none,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => _toggleTask(task),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: task.isDone
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: task.isDone ? Colors.transparent : Colors.grey,
                                      width: 2,
                                    ),
                                  ),
                                  child: task.isDone
                                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        decoration: task.isDone ? TextDecoration.lineThrough : TextDecoration.none,
                                        color: task.isDone ? Colors.grey : Theme.of(context).colorScheme.onSurface,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (task.dueDate != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.access_time,
                                              size: 14,
                                              color: isOverdue ? Colors.red : Colors.grey[600],
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              DateFormat.yMMMd().add_jm().format(task.dueDate!),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isOverdue ? Colors.red : Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: task.priority.color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(task.priority.icon, size: 16, color: task.priority.color),
                                    const SizedBox(width: 4),
                                    Text(
                                      task.priority.name,
                                      style: TextStyle(fontSize: 12, color: task.priority.color, fontWeight: FontWeight.bold),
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
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : () => _showTaskBottomSheet(),
        icon: const Icon(Icons.add),
        label: Text(localizations.addTask),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.settings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(localizations.darkMode),
            value: themeProvider.themeMode == ThemeMode.dark,
            onChanged: (value) {
              themeProvider.setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
            },
            secondary: const Icon(Icons.dark_mode),
          ),
          const Divider(),
          ListTile(
            title: Text(localizations.language),
            trailing: DropdownButton<Locale>(
              value: settingsProvider.locale,
              items: const [
                DropdownMenuItem(value: Locale('uk'), child: Text('Українська')),
                DropdownMenuItem(value: Locale('en'), child: Text('English')),
              ],
              onChanged: (locale) {
                if (locale != null) {
                  settingsProvider.setLocale(locale);
                }
              },
            ),
            leading: const Icon(Icons.language),
          ),
          const Divider(),
          SwitchListTile(
            title: Text(localizations.notifications),
            value: settingsProvider.notificationsEnabled,
            onChanged: (value) {
              settingsProvider.setNotificationsEnabled(value);
            },
            secondary: const Icon(Icons.notifications),
          ),
          if (settingsProvider.notificationsEnabled) ...[
            ListTile(
              title: Text(localizations.reminderTime),
              trailing: TextButton(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: settingsProvider.reminderTime,
                  );
                  if (time != null) {
                    settingsProvider.setReminderTime(time);
                  }
                },
                child: Text(settingsProvider.reminderTime.format(context)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AnalyticsScreen extends StatelessWidget {
  final List<TodoItem> tasks;

  const AnalyticsScreen({super.key, required this.tasks});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final completedCount = tasks.where((t) => t.isDone).length;
    final totalCount = tasks.length;
    final completionRate = totalCount == 0 ? 0 : completedCount / totalCount;

    final lowCount = tasks.where((t) => t.priority == TaskPriority.low).length;
    final mediumCount = tasks.where((t) => t.priority == TaskPriority.medium).length;
    final highCount = tasks.where((t) => t.priority == TaskPriority.high).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.analytics),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('${localizations.totalTasks}: $totalCount', style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 8),
                    Text('${localizations.completedTasks}: $completedCount', style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 8),
                    Text('${localizations.completionRate}: ${(completionRate * 100).toStringAsFixed(1)}%', style: const TextStyle(fontSize: 18)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(localizations.byPriority, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: PieChart(
                PieChartData(
                  sections: [
                    PieChartSectionData(
                      value: lowCount.toDouble(),
                      color: TaskPriority.low.color,
                      title: '${TaskPriority.low.name} ($lowCount)',
                      radius: 50,
                    ),
                    PieChartSectionData(
                      value: mediumCount.toDouble(),
                      color: TaskPriority.medium.color,
                      title: '${TaskPriority.medium.name} ($mediumCount)',
                      radius: 50,
                    ),
                    PieChartSectionData(
                      value: highCount.toDouble(),
                      color: TaskPriority.high.color,
                      title: '${TaskPriority.high.name} ($highCount)',
                      radius: 50,
                    ),
                  ],
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final achievementProvider = Provider.of<AchievementProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.achievements),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAchievementCard(
            icon: Icons.emoji_events,
            title: localizations.firstTask,
            description: localizations.firstTaskDesc,
            isUnlocked: achievementProvider.firstTaskDone,
          ),
          _buildAchievementCard(
            icon: Icons.stars,
            title: localizations.fiveTasks,
            description: localizations.fiveTasksDesc,
            isUnlocked: achievementProvider.fiveTasksDone,
          ),
          _buildAchievementCard(
            icon: Icons.whatshot,
            title: localizations.streak3,
            description: localizations.streak3Desc,
            isUnlocked: achievementProvider.streak3Done,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('${localizations.completedTasks}: ${achievementProvider.tasksCompleted}'),
                  const SizedBox(height: 8),
                  Text('${localizations.currentStreak}: ${achievementProvider.currentStreak} днів'),
                  const SizedBox(height: 8),
                  Text('${localizations.maxStreak}: ${achievementProvider.maxStreak} днів'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard({
    required IconData icon,
    required String title,
    required String description,
    required bool isUnlocked,
  }) {
    return Card(
      color: isUnlocked ? Colors.green.shade50 : Colors.grey.shade200,
      child: ListTile(
        leading: Icon(icon, color: isUnlocked ? Colors.green : Colors.grey, size: 40),
        title: Text(title, style: TextStyle(fontWeight: isUnlocked ? FontWeight.bold : FontWeight.normal)),
        subtitle: Text(description),
        trailing: isUnlocked ? const Icon(Icons.check_circle, color: Colors.green) : const Icon(Icons.lock, color: Colors.grey),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      title: 'To-Do',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
      ),
      themeMode: themeProvider.themeMode,
      locale: settingsProvider.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('uk'), Locale('en')],
      home: const SplashScreen(), // Спочатку показуємо сплеш, потім TodoPage
    );
  }
}