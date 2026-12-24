import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/dismissible_task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/due_date_selector.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_sheet_handle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_extra_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class OldTaskWriter extends TypeAdapter<TaskModel> {
  OldTaskWriter(this.count);
  final int count;
  @override
  int get typeId => 0;
  @override
  TaskModel read(BinaryReader reader) => throw UnimplementedError();
  @override
  void write(BinaryWriter writer, TaskModel task) {
    final fields = <dynamic>[
      task.id,
      task.title,
      task.subtitle,
      task.priority,
      task.category,
      task.time,
      task.isCompleted,
      task.dueDate,
      task.createdAt,
      task.deletedAt,
    ];
    writer.writeByte(count);
    for (var i = 0; i < count; i++) {
      writer.writeByte(i);
      writer.write(fields[i]);
    }
  }
}

void main() {
  for (final count in [7, 9, 10]) {
    test('legacy $count-field record uses safe defaults', () async {
      final dir = await Directory.systemTemp.createTemp('legacy_fields_');
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      Hive.init(dir.path);
      Hive.registerAdapter(OldTaskWriter(count), override: true);
      var box = await Hive.openBox<TaskModel>('legacy');
      await box.add(
        TaskModel(
          id: '1',
          title: 'Old',
          subtitle: '',
          priority: '',
          category: '',
          time: '',
        ),
      );
      await box.close();
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      box = await Hive.openBox<TaskModel>('legacy');
      final task = box.values.single;
      expect(task.deletedAt, isNull);
      expect(task.subtasks, isEmpty);
      expect(task.repeatRule, isNull);
      expect(task.repeat, TaskRepeatRule.none);
    });
  }
  test('subtask JSON round trips and skips malformed entries', () {
    final items = [
      const SubtaskItem(id: '1', title: 'First', isCompleted: true),
    ];
    final decoded = SubtaskItem.decode([
      ...SubtaskItem.encode(items),
      '{',
      '{}',
      'null',
    ]);
    expect(decoded, hasLength(1));
    expect(decoded.first.toMap(), items.first.toMap());
  });
  test('nullable copyWith fields can be explicitly cleared', () {
    final task = TaskModel(
      id: '1',
      title: '',
      subtitle: '',
      priority: '',
      category: '',
      time: '',
      dueDate: DateTime(2026),
      deletedAt: DateTime(2026),
      encodedSubtasks: ['x'],
      repeatRule: 'daily',
    );
    final cleared = task.copyWith(
      dueDate: null,
      deletedAt: null,
      encodedSubtasks: null,
      repeatRule: null,
    );
    expect([
      cleared.dueDate,
      cleared.deletedAt,
      cleared.encodedSubtasks,
      cleared.repeatRule,
    ], everyElement(isNull));
  });
  test('next occurrence respects month ends and leap years', () {
    expect(
      TasksCubit.nextOccurrence(
        DateTime(2025, 1, 31, 9),
        TaskRepeatRule.monthly,
      ),
      DateTime(2025, 2, 28, 9),
    );
    expect(
      TasksCubit.nextOccurrence(
        DateTime(2024, 1, 31, 9),
        TaskRepeatRule.monthly,
      ),
      DateTime(2024, 2, 29, 9),
    );
    expect(
      TasksCubit.nextOccurrence(
        DateTime(2026, 12, 31, 9),
        TaskRepeatRule.daily,
      ),
      DateTime(2027, 1, 1, 9),
    );
    expect(
      TasksCubit.nextOccurrence(
        DateTime(2026, 12, 31, 9),
        TaskRepeatRule.weekly,
      ),
      DateTime(2027, 1, 7, 9),
    );
  });
  test('new fields survive reopening Hive', () async {
    final dir = await Directory.systemTemp.createTemp('task_fields_');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    Hive.registerAdapter(TaskModelAdapter(), override: true);
    var box = await Hive.openBox<TaskModel>('fields');
    await box.add(
      TaskModel(
        id: '1',
        title: 'Test',
        subtitle: '',
        priority: '',
        category: '',
        time: '',
        repeatRule: 'daily',
        encodedSubtasks: SubtaskItem.encode([
          const SubtaskItem(id: 'a', title: 'Part', isCompleted: true),
        ]),
      ),
    );
    await box.close();
    box = await Hive.openBox<TaskModel>('fields');
    expect(box.values.single.repeatRule, 'daily');
    expect(box.values.single.subtasks.single.isCompleted, isTrue);
  });
  test(
    'completion creates one next task and reopening completed task preserves it',
    () async {
      final dir = await Directory.systemTemp.createTemp('recurring_');
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      Hive.init(dir.path);
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      final box = await Hive.openBox<TaskModel>('recurring');
      final task = TaskModel(
        id: '1',
        title: 'Focus',
        subtitle: '',
        priority: 'HIGH',
        category: 'WORK',
        time: '9:00 AM',
        dueDate: DateTime(2024, 1, 31, 9),
        repeatRule: 'monthly',
        encodedSubtasks: SubtaskItem.encode([
          const SubtaskItem(id: 'part', title: 'Part', isCompleted: true),
        ]),
      );
      await box.add(task);
      final cubit = TasksCubit(
        TaskRepository(box: box, clock: () => DateTime(2024, 1, 1)),
      );
      final next = await cubit.toggleTask(task);
      expect(box.length, 2);
      expect(task.isCompleted, isTrue);
      expect(next!.dueDate, DateTime(2024, 2, 29, 9));
      expect(next.subtasks.single.isCompleted, isFalse);
      expect(next.subtasks.single.id, isNot('part'));
      await cubit.toggleTask(task);
      expect(task.isCompleted, isFalse);
      expect(box.length, 2);
      await cubit.close();
    },
  );
  testWidgets('subtasks trim, toggle and remove', (tester) async {
    var items = <SubtaskItem>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => TaskExtraFields(
              dueDate: null,
              repeat: TaskRepeatRule.none,
              subtasks: items,
              onRepeatChanged: (_) {},
              onSubtasksChanged: (value) => setState(() => items = value),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '  Part  ');
    await tester.tap(find.byTooltip('Add subtask'));
    await tester.pump();
    expect(items.single.title, 'Part');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(items.single.isCompleted, isTrue);
    await tester.tap(find.byTooltip('Remove subtask'));
    await tester.pump();
    expect(items, isEmpty);
  });
  testWidgets('all task chips fit 360 pixels', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskCard(
            title: 'Task',
            subtitle: '',
            time: '9:00 AM',
            isCompleted: false,
            priority: 'HIGH',
            category: 'LONG CATEGORY',
            dueDate: DateTime(2020),
            repeat: TaskRepeatRule.daily,
            subtasks: const [
              SubtaskItem(id: '1', title: 'Part', isCompleted: true),
              SubtaskItem(id: '2', title: 'Next'),
            ],
            onDelete: () {},
            onToggle: () {},
            onCardTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final editing in [false, true]) {
    testWidgets(
      editing
          ? 'edit sheet subtasks and clearing due date'
          : 'add sheet subtasks and clearing due date',
      (tester) async {
        late Directory dir;
        late Box<TaskModel> box;
        late TasksCubit cubit;
        final task = TaskModel(
          id: 'edit',
          title: 'Edit task',
          subtitle: '',
          priority: 'HIGH',
          category: 'WORK',
          time: '9:00 AM',
          dueDate: DateTime(2026, 1, 1, 9),
          repeatRule: 'weekly',
        );
        await tester.runAsync(() async {
          dir = await Directory.systemTemp.createTemp('sheet_test_');
          Hive.init(dir.path);
          Hive.registerAdapter(TaskModelAdapter(), override: true);
          box = await Hive.openBox<TaskModel>('sheet');
          if (editing) await box.add(task);
          cubit = TasksCubit(TaskRepository(box: box));
          await cubit.fetchAllTasks();
        });
        await tester.pumpWidget(
          BlocProvider<TasksCubit>.value(
            value: cubit,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => editing
                          ? EditTaskBottomSheet(taskToEdit: task)
                          : AddTaskBottomSheet(
                              initialDueDate: DateTime(2026, 1, 1, 9),
                            ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final handleTop = tester.getTopLeft(find.byType(TaskSheetHandle));
        if (!editing) {
          await tester.enterText(
            find.byType(TextFormField).first,
            'Added task',
          );
          await tester.ensureVisible(find.text('Daily'));
          await tester.tap(find.text('Daily'));
          await tester.pumpAndSettle();
        }
        final input = find.widgetWithText(TextField, 'Add a subtask');
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(TaskSheetHandle)), handleTop);
        await tester.enterText(input, '   ');
        await tester.tap(find.byTooltip('Add subtask'));
        await tester.pump();
        expect(find.byType(Checkbox), findsNothing);
        await tester.enterText(input, '  First step  ');
        await tester.tap(find.byTooltip('Add subtask'));
        await tester.pump();
        expect(find.text('First step'), findsOneWidget);
        await tester.tap(find.byType(Checkbox));
        await tester.pump();
        expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
        await tester.enterText(input, 'Remove me');
        await tester.tap(find.byTooltip('Add subtask'));
        await tester.pump();
        await tester.tap(find.byTooltip('Remove subtask').last);
        await tester.pump();
        expect(find.text('Remove me'), findsNothing);
        final selector = find.byType(DueDateSelector);
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TaskExtraFields>(find.byType(TaskExtraFields)).repeat,
          editing ? TaskRepeatRule.weekly : TaskRepeatRule.daily,
        );
        await tester.tap(
          find.descendant(
            of: selector,
            matching: find.byIcon(Icons.close_rounded),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TaskExtraFields>(find.byType(TaskExtraFields)).repeat,
          TaskRepeatRule.none,
        );
        expect(find.text('Set a due date to repeat'), findsOneWidget);
        final submit = find.text(editing ? 'Update Task' : 'Task Scheduled');
        await tester.ensureVisible(submit);
        await tester.runAsync(() async {
          final changed = cubit.stream.first;
          await tester.tap(submit);
          await changed.timeout(const Duration(seconds: 5));
        });
        await tester.pumpAndSettle();
        final stored = box.values.single;
        expect(stored.repeatRule, isNull);
        expect(stored.dueDate, isNull);
        expect(stored.subtasks.single.title, 'First step');
        expect(stored.subtasks.single.isCompleted, isTrue);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          await cubit.close();
          await Hive.close();
          await dir.delete(recursive: true);
        });
      },
    );
  }

  testWidgets('recurring completion shows scheduled next snackbar', (
    tester,
  ) async {
    late Directory dir;
    late Box<TaskModel> box;
    late TasksCubit cubit;
    final task = TaskModel(
      id: 'repeat',
      title: 'Focus',
      subtitle: '',
      priority: 'MEDIUM',
      category: 'WORK',
      time: '9:00 AM',
      dueDate: DateTime(2026, 1, 31, 9),
      repeatRule: 'monthly',
    );
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('snackbar_test_');
      Hive.init(dir.path);
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      box = await Hive.openBox<TaskModel>('snackbar');
      await box.add(task);
      cubit = TasksCubit(TaskRepository(box: box));
      await cubit.fetchAllTasks();
    });
    await tester.pumpWidget(
      BlocProvider<TasksCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(body: DismissibleTaskCard(task: task)),
        ),
      ),
    );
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Scheduled next "Focus" for Feb 28'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.duration, const Duration(seconds: 4));
    expect(snack.persist, isFalse);
    expect(box.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await cubit.close();
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });
}
