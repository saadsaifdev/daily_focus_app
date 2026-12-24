import 'dart:io';

import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/main.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_status_control.dart';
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
    await tester.pumpAndSettle();
    expect(find.text('Repository task'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adding a task saves it to Hive and updates the list', (
    tester,
  ) async {
    await tester.pumpWidget(const DailyFocusApp());
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    expect(find.text('legacy time'), findsOneWidget);
    final cubit = tester.element(find.byType(TaskCard)).read<TasksCubit>();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'details');
    await tester.tap(find.text('Active 1'));
    await tester.pumpAndSettle();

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
    expect(find.text('Active 0'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);
    await tester.tap(find.text('Done 1'));
    await tester.pumpAndSettle();
    expect(find.text('Updated'), findsOneWidget);

    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to Trash').last);
      await tester.pumpAndSettle();
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.values.single.deletedAt, isNotNull);
    expect(find.byType(TaskCard), findsNothing);
  });
  testWidgets('search reset and status keep overall progress', (tester) async {
    await tester.runAsync(
      () => box.addAll([
        TaskModel(
          id: 'a',
          title: 'Alpha',
          subtitle: 'Secret notes',
          priority: 'HIGH',
          category: 'WORK',
          time: '',
        ),
        TaskModel(
          id: 'b',
          title: 'Beta',
          subtitle: '',
          priority: 'LOW',
          category: 'WORK',
          time: '',
          isCompleted: true,
        ),
      ]),
    );
    await tester.pumpWidget(const DailyFocusApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(find.byIcon(Icons.search), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'SECRET');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear search'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(find.text('Beta'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'SECRET');
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
    expect(find.text('1 of 2 tasks completed'), findsOneWidget);
    expect(find.text('Active 1'), findsOneWidget);
    expect(find.text('All 2'), findsOneWidget);
    expect(find.text('Done 1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pumpAndSettle();
    expect(find.text('No tasks match your search or filters'), findsOneWidget);
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    expect(find.text('Alpha'), findsOneWidget);
    await tester.tap(find.text('Done 1'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsNothing);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.text('1 of 2 tasks completed'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Beta');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    final cubit = tester.element(find.byType(TaskCard)).read<TasksCubit>();
    expect(cubit.searchQuery, isEmpty);
  });
  testWidgets('order sheet selects a sort option', (tester) async {
    await tester.pumpWidget(const DailyFocusApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Oldest'));
    await tester.pumpAndSettle();
    final cubit = tester.element(find.text('Oldest')).read<TasksCubit>();
    expect(cubit.sortOption.name, 'oldest');
    expect(find.text('Oldest'), findsOneWidget);
    expect(find.text('Sort by'), findsNothing);
  });
  testWidgets('status control fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskStatusControl(
            selected: TaskStatusFilter.all,
            total: 12345,
            completed: 12345,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('All 12345'), findsOneWidget);
    expect(find.text('Active 0'), findsOneWidget);
    expect(find.text('Done 12345'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
