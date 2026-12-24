import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this.repository) : super(TasksInitial());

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
    final all = await repository.load();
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

  Future<void> saveTask(TaskModel task) async {
    await repository.save(task);
    if (!isClosed) await fetchAllTasks();
  }

  Future<void> moveTaskToTrash(TaskModel task) async {
    await repository.moveToTrash(task);
    if (!isClosed) await fetchAllTasks();
  }

  Future<bool> restoreTaskById(String id) async {
    final restored = await repository.restoreById(id);
    if (restored && !isClosed) await fetchAllTasks();
    return restored;
  }

  Future<void> permanentlyDeleteTask(TaskModel task) async {
    if (task.isInBox && task.deletedAt != null) {
      await repository.delete(task);
      if (!isClosed) await fetchAllTasks();
    }
  }

  Future<void> emptyTrash() async {
    await repository.emptyTrash();
    if (!isClosed) await fetchAllTasks();
  }
}
