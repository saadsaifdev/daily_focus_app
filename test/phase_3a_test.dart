import 'dart:io';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_form.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/dismissible_task_card.dart';
import 'package:daily_focus_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

void main() {
  late Directory dir;
  late Box<TaskModel> box;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('phase3_');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TaskModelAdapter());
    box = await Hive.openBox<TaskModel>(kTaskBox);
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  TaskModel task(String id, {DateTime? due, bool completed = false}) =>
      TaskModel(
        id: id,
        title: id,
        subtitle: 'details',
        priority: 'HIGH',
        category: 'WORK',
        time: '5:20 PM',
        dueDate: due,
        createdAt: DateTime(2024),
        isCompleted: completed,
      );

  testWidgets('calendar filters days and navigates weeks and today', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final next = DateTime(today.year, today.month, today.day + 7);
    await tester.runAsync(
      () => box.addAll([
        task('today pending', due: today),
        task('today done', due: today, completed: true),
        task('next week', due: next),
        task('legacy'),
      ]),
    );
    await tester.pumpWidget(const DailyFocusApp());
    await tester.tap(find.byIcon(Icons.calendar_month_rounded));
    await tester.pumpAndSettle();
    expect(find.text('today pending'), findsOneWidget);
    expect(find.text('today done'), findsOneWidget);
    expect(find.text('legacy'), findsNothing);
    expect(find.text('2 tasks'), findsOneWidget);
    final dots = tester.widgetList<Container>(find.byType(Container)).where((
      c,
    ) {
      final d = c.decoration;
      return d is BoxDecoration &&
          d.shape == BoxShape.circle &&
          (d.color == AppTheme.secondary ||
              d.color == AppTheme.onPrimaryContainer.withValues(alpha: .7));
    });
    expect(dots.length, greaterThanOrEqualTo(2));
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('next week'), findsOneWidget);
    expect(
      find.text(DateFormat('MMMM yyyy', 'en_US').format(next)),
      findsOneWidget,
    );
    expect(find.text('1 task'), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('today pending'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous week'));
    await tester.pumpAndSettle();
    expect(find.text('No tasks for this day'), findsOneWidget);
  });

  testWidgets('swipe and trash undo restore fresh Hive objects', (
    tester,
  ) async {
    final original = task(
      'restore me',
      due: DateTime(2028, 2, 3, 9, 30),
      completed: true,
    );
    await tester.runAsync(() => box.add(original));
    await tester.pumpWidget(const DailyFocusApp());
    final cubit = tester
        .element(find.byType(DismissibleTaskCard))
        .read<TasksCubit>();
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.isEmpty, isTrue);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.tap(find.text('Undo'));
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    final restored = box.values.single;
    expect(restored, isNot(same(original)));
    expect(restored.id, original.id);
    expect(restored.dueDate, original.dueDate);
    expect(restored.createdAt, original.createdAt);
    expect(restored.isCompleted, isTrue);
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.isEmpty, isTrue);
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.tap(find.text('Undo'));
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.values.single, isNot(same(restored)));
    expect(box.values.single.subtitle, 'details');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a task persists the selected due date and time', (
    tester,
  ) async {
    await tester.pumpWidget(const DailyFocusApp());
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'dated task');
    await tester.ensureVisible(find.text('No due date'));
    await tester.tap(find.text('No due date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    final cubit = tester.element(find.byType(AddTaskForm)).read<AddTaskCubit>();
    await tester.ensureVisible(find.text('Task Scheduled'));
    await tester.runAsync(() async {
      final saved = cubit.stream.firstWhere((state) => state is AddTaskSuccess);
      await tester.tap(find.text('Task Scheduled'));
      await saved.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    final date = box.values.single.dueDate;
    expect(date, isNotNull);
    expect(box.values.single.time, DateFormat('h:mm a', 'en_US').format(date!));
    await tester.runAsync(() async {
      await box.close();
      box = await Hive.openBox<TaskModel>(kTaskBox);
    });
    expect(box.values.single.dueDate, date);
  });

  testWidgets('edit date picker sets and clears due date while keeping time', (
    tester,
  ) async {
    await tester.runAsync(() => box.add(task('edit legacy')));
    await tester.pumpWidget(const DailyFocusApp());
    final cubit = tester
        .element(find.byType(DismissibleTaskCard))
        .read<TasksCubit>();
    await tester.tap(find.text('edit legacy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('No due date'));
    await tester.tap(find.text('No due date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Due: '), findsOneWidget);
    await tester.ensureVisible(find.text('Update Task'));
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.tap(find.text('Update Task'));
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    final date = box.values.single.dueDate;
    expect(date, isNotNull);
    expect(box.values.single.time, DateFormat('h:mm a', 'en_US').format(date!));
    await tester.tap(find.text('edit legacy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.close_rounded));
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.ensureVisible(find.text('Update Task'));
    await tester.runAsync(() async {
      final refresh = cubit.stream.first;
      await tester.tap(find.text('Update Task'));
      await refresh.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(box.values.single.dueDate, isNull);
    expect(box.values.single.time, DateFormat('h:mm a', 'en_US').format(date));
    await tester.runAsync(() async {
      await box.close();
      box = await Hive.openBox<TaskModel>(kTaskBox);
    });
    expect(box.values.single.dueDate, isNull);
  });
}
