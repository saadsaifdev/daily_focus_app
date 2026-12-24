import 'dart:io';

import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Box<TaskModel> box;
  late TasksCubit cubit;
  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('filters_');
    addTearDown(() async {
      await cubit.close();
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TaskModelAdapter());
    box = await Hive.openBox<TaskModel>('tasks');
    TaskModel task(
      String id,
      String title,
      String subtitle,
      String priority, {
      bool completed = false,
      DateTime? created,
      DateTime? due,
    }) => TaskModel(
      id: id,
      title: title,
      subtitle: subtitle,
      priority: priority,
      category: 'WORK',
      time: '',
      isCompleted: completed,
      createdAt: created,
      dueDate: due,
    );
    await box.addAll([
      task(
        'a',
        'Alpha',
        'Meeting notes',
        'HIGH',
        created: DateTime(2024),
        due: DateTime(2026),
      ),
      task(
        'b',
        'Beta',
        'Review',
        'HIGH',
        completed: true,
        created: DateTime(2025),
        due: DateTime(2025),
      ),
      task('c', 'Legacy', 'Other', 'LOW'),
    ]);
    cubit = TasksCubit(TaskRepository(box: box));
    await cubit.fetchAllTasks();
  });
  List<String> ids() => cubit.visibleTasks.map((t) => t.id).toList();
  test('search and status compose and reset', () {
    cubit.updateSearchQuery('ALP');
    expect(ids(), ['a']);
    cubit.updateSearchQuery('mEETing');
    expect(ids(), ['a']);
    cubit.updateStatusFilter(TaskStatusFilter.completed);
    expect(ids(), isEmpty);
    cubit.resetFilters();
    expect(cubit.searchQuery, '');
    expect(cubit.statusFilter, TaskStatusFilter.all);
    expect(ids().length, 3);
    cubit.updateStatusFilter(TaskStatusFilter.pending);
    expect(ids(), ['a', 'c']);
    cubit.updateStatusFilter(TaskStatusFilter.completed);
    expect(ids(), ['b']);
    cubit.updateStatusFilter(TaskStatusFilter.all);
    expect(ids().length, 3);
  });
  test('sorts dates and priority with legacy dates last', () {
    expect(ids(), ['b', 'a', 'c']);
    cubit.updateSortOption(TaskSortOption.oldest);
    expect(ids(), ['a', 'b', 'c']);
    cubit.updateSortOption(TaskSortOption.dueDate);
    expect(ids(), ['b', 'a', 'c']);
    cubit.updateSortOption(TaskSortOption.priority);
    expect(ids(), ['b', 'a', 'c']);
  });
}
