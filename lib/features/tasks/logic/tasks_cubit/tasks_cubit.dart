import 'package:daily_focus_app/core/services/notification_service.dart';
import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:intl/intl.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(
    this.repository, {
    NotificationService? notifications,
    SettingsService? settings,
  }) : notifications = notifications ?? const NoopNotificationService(),
       settings = settings ?? SettingsService(),
       super(TasksInitial());
  final NotificationService notifications;
  final SettingsService settings;

  Future<void> syncReminder(TaskModel task) async {
    try {
      if (settings.notificationsEnabled &&
          reminderTimeForTask(task, now: repository.now) != null) {
        await notifications.scheduleTaskReminder(task);
      } else {
        await notifications.cancelTaskReminder(task.id);
      }
    } catch (error) {
      debugPrint("Reminder synchronization failed: $error");
    }
  }

  Future<void> reconcileReminders() async {
    try {
      await notifications.rescheduleActiveTasks(
        repository.getAll(),
        notificationsEnabled: settings.notificationsEnabled,
      );
    } catch (error) {
      debugPrint("Reminder reconciliation failed: $error");
    }
  }

  final TaskRepository repository;

  // All tasks from Hive (source of truth for ProgressCard & pending count).
  List<TaskModel>? tasks;

  // Filtered and sorted tasks (source of truth for the task list UI).
  List<TaskModel> visibleTasks = [];
  List<TaskModel> trashedTasks = [];
  int get trashedCount => trashedTasks.length;

  String searchQuery = '';
  TaskStatusFilter statusFilter = TaskStatusFilter.all;
  TaskSortOption sortOption = TaskSortOption.newest;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty || statusFilter != TaskStatusFilter.all;

  Future<void> fetchAllTasks() async {
    final before = repository.getAll();
    final all = await repository.load();
    final ids = all.map((task) => task.id).toSet();
    for (final task in before.where((task) => !ids.contains(task.id))) {
      try {
        await notifications.cancelTaskReminder(task.id);
      } catch (error) {
        debugPrint("Reminder cancellation failed: $error");
      }
    }
    if (isClosed) return;
    tasks = all.where((task) => task.deletedAt == null).toList();
    trashedTasks = all.where((task) => task.deletedAt != null).toList()
      ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
    _applyFiltersAndSort();
    emit(TasksSuccess());
  }

  void updateSearchQuery(String query) {
    if (searchQuery == query) return;
    searchQuery = query;
    _applyFiltersAndSort();
    emit(TasksSuccess());
  }

  void updateStatusFilter(TaskStatusFilter filter) {
    if (statusFilter == filter) return;
    statusFilter = filter;
    _applyFiltersAndSort();
    emit(TasksSuccess());
  }

  void updateSortOption(TaskSortOption option) {
    if (sortOption == option) return;
    sortOption = option;
    _applyFiltersAndSort();
    emit(TasksSuccess());
  }

  void resetFilters() {
    if (!hasActiveFilters) return;
    searchQuery = '';
    statusFilter = TaskStatusFilter.all;
    _applyFiltersAndSort();
    emit(TasksSuccess());
  }

  void _applyFiltersAndSort() {
    final allTasks = tasks ?? const <TaskModel>[];
    final query = searchQuery.trim().toLowerCase();

    final result = allTasks.where((task) {
      final matchesStatus = switch (statusFilter) {
        TaskStatusFilter.all => true,
        TaskStatusFilter.pending => !task.isCompleted,
        TaskStatusFilter.completed => task.isCompleted,
      };

      final matchesSearch =
          query.isEmpty ||
          task.title.toLowerCase().contains(query) ||
          task.subtitle.toLowerCase().contains(query);

      return matchesStatus && matchesSearch;
    }).toList();

    result.sort(_compareTasks);
    visibleTasks = result;
  }

  int _compareTasks(TaskModel a, TaskModel b) {
    return switch (sortOption) {
      TaskSortOption.newest => _compareNullableDates(
        a.createdAt,
        b.createdAt,
        descending: true,
      ),
      TaskSortOption.oldest => _compareNullableDates(a.createdAt, b.createdAt),
      TaskSortOption.dueDate => _compareNullableDates(a.dueDate, b.dueDate),
      TaskSortOption.priority => _compareByPriority(a, b),
    };
  }

  int _compareByPriority(TaskModel a, TaskModel b) {
    final priorityDiff = TaskPriority.fromStoredString(
      a.priority,
    ).index.compareTo(TaskPriority.fromStoredString(b.priority).index);

    if (priorityDiff != 0) return priorityDiff;

    return _compareNullableDates(a.createdAt, b.createdAt, descending: true);
  }

  int _compareNullableDates(
    DateTime? a,
    DateTime? b, {
    bool descending = false,
  }) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return descending ? b.compareTo(a) : a.compareTo(b);
  }

  Future<TaskModel?> toggleTask(TaskModel task) async {
    if (task.deletedAt != null) return null;
    final old = task.isCompleted;
    TaskModel? next;
    if (!old && task.dueDate != null && task.repeat != TaskRepeatRule.none) {
      final due = nextOccurrence(task.dueDate!, task.repeat);
      next = task.copyWith(
        id: newTaskItemId(),
        isCompleted: false,
        dueDate: due,
        createdAt: repository.now,
        deletedAt: null,
        time: DateFormat('h:mm a', 'en_US').format(due),
        encodedSubtasks: SubtaskItem.encode(
          task.subtasks
              .map(
                (item) => SubtaskItem(id: newTaskItemId(), title: item.title),
              )
              .toList(),
        ),
      );
    }
    task.isCompleted = !old;
    try {
      if (next == null) {
        await repository.save(task);
      } else {
        await repository.saveCompletionWithNext(task, next);
      }
    } catch (_) {
      task.isCompleted = old;
      rethrow;
    }
    await syncReminder(task);
    if (next != null) await syncReminder(next);
    if (!isClosed) await fetchAllTasks();
    return next;
  }

  static DateTime nextOccurrence(DateTime due, TaskRepeatRule repeat) {
    final monthOffset = repeat == TaskRepeatRule.monthly ? 1 : 0;
    final first = DateTime(due.year, due.month + monthOffset, 1);
    final last = DateTime(first.year, first.month + 1, 0).day;
    final day = repeat == TaskRepeatRule.monthly
        ? due.day.clamp(1, last)
        : due.day +
              (repeat == TaskRepeatRule.daily
                  ? 1
                  : repeat == TaskRepeatRule.weekly
                  ? 7
                  : 0);
    final constructor = due.isUtc ? DateTime.utc : DateTime.new;
    return constructor(
      first.year,
      first.month,
      day,
      due.hour,
      due.minute,
      due.second,
      due.millisecond,
      due.microsecond,
    );
  }

  Future<void> saveTask(TaskModel task) async {
    await repository.save(task);
    await syncReminder(task);
    if (!isClosed) await fetchAllTasks();
  }

  Future<void> moveTaskToTrash(TaskModel task) async {
    await repository.moveToTrash(task);
    await syncReminder(task);
    if (!isClosed) await fetchAllTasks();
  }

  Future<bool> restoreTaskById(String id) async {
    final restored = await repository.restoreById(id);
    if (restored) {
      final task = repository
          .getAll()
          .where((task) => task.id == id && task.deletedAt == null)
          .firstOrNull;
      if (task != null) await syncReminder(task);
      if (!isClosed) await fetchAllTasks();
    }
    return restored;
  }

  Future<void> permanentlyDeleteTask(TaskModel task) async {
    if (task.isInBox && task.deletedAt != null) {
      await repository.delete(task);
      await syncReminder(task);
      if (!isClosed) await fetchAllTasks();
    }
  }

  Future<void> emptyTrash() async {
    final trashed = repository
        .getAll()
        .where((task) => task.deletedAt != null)
        .toList();
    await repository.emptyTrash();
    for (final task in trashed) {
      await syncReminder(task);
    }
    if (!isClosed) await fetchAllTasks();
  }
}
