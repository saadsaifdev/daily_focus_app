import 'dart:async';
import 'package:daily_focus_app/core/services/notification_service.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/simple_bloc_observer.dart';
import 'package:daily_focus_app/features/tasks/presentation/views/tasks_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  Bloc.observer = SimpleBlocObserver();

  Hive.registerAdapter(TaskModelAdapter());
  await Hive.openBox<TaskModel>(kTaskBox);
  await Hive.openBox<dynamic>('settings_box');
  runApp(DailyFocusApp(notificationService: LocalNotificationService()));
}

class DailyFocusApp extends StatefulWidget {
  const DailyFocusApp({super.key, this.notificationService});
  final NotificationService? notificationService;
  @override
  State<DailyFocusApp> createState() => _DailyFocusAppState();
}

class _DailyFocusAppState extends State<DailyFocusApp> {
  final navigatorKey = GlobalKey<NavigatorState>();
  late final NotificationService notifications;
  late final SettingsService settings;
  late final TasksCubit cubit;
  String? pendingTaskId;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    notifications =
        widget.notificationService ?? const NoopNotificationService();
    settings = SettingsService(
      box: Hive.isBoxOpen('settings_box')
          ? Hive.box<dynamic>('settings_box')
          : null,
    );
    cubit = TasksCubit(
      TaskRepository(),
      notifications: notifications,
      settings: settings,
    );
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      await notifications.init(onNotificationTap: _onTap);
    } catch (error) {
      debugPrint('Notification initialization failed: $error');
    }
    if (!mounted) return;
    try {
      await cubit.fetchAllTasks();
      if (!mounted) return;
      await cubit.reconcileReminders();
    } catch (error) {
      debugPrint('Task initialization failed: $error');
    }
    if (!mounted) return;
    ready = true;
    _showPending();
  }

  void _onTap(String id) {
    if (!mounted) return;
    pendingTaskId = id;
    if (ready) _showPending();
  }

  void _showPending() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ready || pendingTaskId == null) return;
      final navigator = navigatorKey.currentState;
      if (navigator == null || !navigator.mounted) return;
      final id = pendingTaskId!;
      pendingTaskId = null;
      final matches = (cubit.tasks ?? <TaskModel>[]).where(
        (task) => task.id == id && task.deletedAt == null,
      );
      if (matches.isEmpty) return;
      showModalBottomSheet<void>(
        context: navigator.context,
        isScrollControlled: true,
        backgroundColor: kCardBackgroundColor,
        builder: (_) => EditTaskBottomSheet(taskToEdit: matches.first),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    unawaited(cubit.close());
    settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepositoryProvider<SettingsHolder>.value(
        value: SettingsHolder(settings),
        child: BlocProvider<TasksCubit>.value(
          value: cubit,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            home: const TasksView(),
          ),
        ),
      );
}
