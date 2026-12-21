import 'dart:io';

import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/main.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_form.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Box<TaskModel> box;

  setUp(() async {
    final hiveDirectory = await Directory.systemTemp.createTemp('focus_test_');
    addTearDown(() async {
      await Hive.close();
      await hiveDirectory.delete(recursive: true);
    });
    Hive.init(hiveDirectory.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    box = await Hive.openBox<TaskModel>(kTaskBox);
  });

  testWidgets('App and repository use the already-open typed task box', (
    tester,
  ) async {
    final repository = TaskRepository();
    final task = TaskModel(
      id: 'repository-task',
      title: 'Repository task',
      subtitle: '',
      priority: 'MEDIUM',
      category: 'WORK',
      time: '5:20 PM',
    );
    await tester.runAsync(() => repository.add(task));

    expect(box.values.single, same(task));
    expect(repository.getAll().single, same(task));

    await tester.pumpWidget(const DailyFocusApp());
    expect(find.text('Repository task'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adding a task saves it to Hive and updates the list', (
    tester,
  ) async {
    await tester.pumpWidget(const DailyFocusApp());
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    final submit = find.text('Task Scheduled');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Task title is required'), findsOneWidget);
    expect(box.isEmpty, isTrue);

    final titleField = find.byType(TextFormField).first;
    await tester.ensureVisible(titleField);
    await tester.enterText(titleField, 'Review notes');
    await tester.ensureVisible(submit);
    final cubit = tester.element(find.byType(AddTaskForm)).read<AddTaskCubit>();
    await tester.runAsync(() async {
      final saved = cubit.stream.firstWhere((state) => state is AddTaskSuccess);
      await tester.tap(submit);
      await saved.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();

    expect(find.byType(AddTaskForm), findsNothing);
    expect(find.text('Review notes'), findsOneWidget);
    expect(box.values.single.title, 'Review notes');
    expect(
      box.values.single.time,
      matches(RegExp(r'^(1[0-2]|[1-9]):[0-5][0-9] (AM|PM)$')),
    );
  });

  testWidgets('Editing, toggling and deleting refresh the Hive-backed list', (
    tester,
  ) async {
    await tester.runAsync(
      () => box.add(
        TaskModel(
          id: '1',
          title: 'Original',
          subtitle: 'Details',
          priority: 'MEDIUM',
          category: 'WORK',
          time: 'legacy time',
        ),
      ),
    );
    await tester.pumpWidget(const DailyFocusApp());
    expect(find.text('legacy time'), findsOneWidget);
    final cubit = tester.element(find.byType(TaskCard)).read<TasksCubit>();

    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Updated');
    final update = find.text('Update Task');
    await tester.ensureVisible(update);
    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(update);
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(find.text('Updated'), findsOneWidget);
    expect(box.values.single.title, 'Updated');
    expect(box.values.single.subtitle, 'Details');
    expect(box.values.single.time, 'legacy time');

    final toggle = find
        .descendant(
          of: find.byType(TaskCard),
          matching: find.byType(GestureDetector),
        )
        .first;
    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(toggle);
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.values.single.isCompleted, isTrue);
    expect(find.text('0 PENDING'), findsOneWidget);

    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(find.byIcon(Icons.delete_outline));
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.isEmpty, isTrue);
    expect(find.byType(TaskCard), findsNothing);
  });
}
