import 'dart:io';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/dismissible_task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_snackbar.dart';
import 'package:daily_focus_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory dir;
  late Box<TaskModel> box;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('trash_test_');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TaskModelAdapter());
    box = await Hive.openBox<TaskModel>(kTaskBox);
  });
  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  TaskModel task(
    String title, {
    DateTime? deletedAt,
    DateTime? dueDate,
    bool completed = false,
  }) => TaskModel(
    id: title,
    title: title,
    subtitle: 'Details',
    priority: 'HIGH',
    category: 'WORK',
    time: '9:30 AM',
    dueDate: dueDate,
    createdAt: DateTime(2024),
    deletedAt: deletedAt,
    isCompleted: completed,
  );

  test(
    'purges at 30 days, isolates active tasks, persists trash, and safely restores by id',
    () async {
      final now = DateTime(2026, 6, 30, 12);
      final aged = task(
        'expired',
        deletedAt: now.subtract(const Duration(days: 30)),
      );
      final kept = task(
        'kept',
        deletedAt: now.subtract(const Duration(days: 29)),
        dueDate: DateTime(2026, 7, 2),
        completed: true,
      );
      final active = task('active');
      await box.addAll([aged, kept, active]);
      final cubit = TasksCubit(TaskRepository(box: box, clock: () => now));
      await cubit.fetchAllTasks();
      expect(box.values.map((t) => t.id), isNot(contains('expired')));
      expect(cubit.tasks!.map((t) => t.id), ['active']);
      expect(cubit.trashedTasks.map((t) => t.id), ['kept']);
      expect(TaskRepository.daysLeft(kept.deletedAt!, now: now), 1);
      expect(TaskRepository.daysLeft(now, now: now), 30);
      expect(
        TaskRepository.daysLeft(
          now.subtract(const Duration(days: 31)),
          now: now,
        ),
        0,
      );
      cubit.updateSearchQuery('kept');
      expect(cubit.visibleTasks, isEmpty);
      await box.close();
      box = await Hive.openBox<TaskModel>(kTaskBox);
      expect(
        box.values.singleWhere((t) => t.id == 'kept').deletedAt,
        isNotNull,
      );
      final repo = TaskRepository(box: box, clock: () => now);
      expect(await repo.restoreById('kept'), isTrue);
      expect(await repo.restoreById('kept'), isFalse);
      expect(box.length, 2);
      expect(
        box.values.singleWhere((t) => t.id == 'kept').dueDate,
        DateTime(2026, 7, 2),
      );
      expect(box.values.singleWhere((t) => t.id == 'kept').isCompleted, isTrue);
      await cubit.close();
    },
  );

  test('picker theme provides selected and unselected contrast', () {
    final theme = AppTheme.dark.timePickerTheme;
    final selected = <WidgetState>{WidgetState.selected};
    final normal = <WidgetState>{};
    expect(
      (theme.hourMinuteColor! as WidgetStateColor).resolve(selected),
      AppTheme.primaryContainer,
    );
    expect(
      (theme.hourMinuteTextColor! as WidgetStateColor).resolve(selected),
      AppTheme.onPrimaryContainer,
    );
    expect(
      (theme.dayPeriodColor! as WidgetStateColor).resolve(normal),
      AppTheme.surfaceContainer,
    );
    expect(
      (theme.dayPeriodColor! as WidgetStateColor).resolve(selected),
      AppTheme.primaryContainer,
    );
    expect(
      (theme.dayPeriodTextColor! as WidgetStateColor).resolve(selected),
      AppTheme.onPrimaryContainer,
    );
    expect(theme.hourMinuteColor!.computeLuminance(), greaterThanOrEqualTo(0));
  });

  testWidgets(
    'cancel swipe and trash, confirm move and undo without overlap or duplication',
    (tester) async {
      final item = task('Focus task', dueDate: DateTime.now(), completed: true);
      await tester.runAsync(() => box.add(item));
      await tester.pumpWidget(const DailyFocusApp());
      await tester.pumpAndSettle();
      final cubit = tester
          .element(find.byType(DismissibleTaskCard))
          .read<TasksCubit>();
      await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Move to Trash?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(item.deletedAt, isNull);
      expect(find.text('Focus task'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(item.deletedAt, isNull);
      await tester.runAsync(() async {
        final refreshed = cubit.stream.first;
        await tester.tap(find.byIcon(Icons.delete_outline));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to Trash').last);
        await tester.pumpAndSettle();
        await refreshed.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      expect(item.deletedAt, isNotNull);
      expect(box.length, 1);
      final message = find.text('Moved "Focus task" to Trash');
      expect(message, findsOneWidget);
      expect(tester.widget<Text>(message).style!.color, AppTheme.onSurface);
      final snackRect = tester.getRect(find.byType(SnackBar));
      final fabRect = tester.getRect(find.byType(FloatingActionButton));
      expect(snackRect.overlaps(fabRect), isFalse);
      await tester.runAsync(() async {
        await tester.tap(find.text('Undo'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      expect(item.deletedAt, isNull);
      expect(box.length, 1);
      expect(item.dueDate, isNotNull);
      expect(item.time, '9:30 AM');
      expect(item.isCompleted, isTrue);
    },
  );

  testWidgets(
    'Trash view restores, permanently deletes and empties after confirmation',
    (tester) async {
      final now = DateTime.now();
      await tester.runAsync(
        () => box.addAll([
          task('restore', deletedAt: now, dueDate: now, completed: true),
          task('delete', deletedAt: now.subtract(const Duration(days: 29))),
          task('empty', deletedAt: now),
        ]),
      );
      await tester.pumpWidget(const DailyFocusApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Trash').last);
      await tester.pumpAndSettle();
      expect(find.text('30 days left'), findsNWidgets(2));
      expect(find.text('1 day left'), findsOneWidget);
      final cubit = tester.element(find.text('Trash')).read<TasksCubit>();
      final restoreCard = find
          .ancestor(of: find.text('restore'), matching: find.byType(Container))
          .first;
      await tester.runAsync(() async {
        await tester.tap(
          find.descendant(of: restoreCard, matching: find.text('Restore')),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(
        box.values.singleWhere((t) => t.id == 'restore').deletedAt,
        isNull,
      );
      final deleteCard = find
          .ancestor(of: find.text('delete'), matching: find.byType(Container))
          .first;
      await tester.tap(
        find.descendant(of: deleteCard, matching: find.text('Delete')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(box.length, 3);
      await tester.runAsync(() async {
        final refreshed = cubit.stream.first;
        await tester.tap(
          find.descendant(of: deleteCard, matching: find.text('Delete')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        await refreshed.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      expect(box.length, 2);
      await tester.runAsync(() async {
        final refreshed = cubit.stream.first;
        await tester.tap(find.text('Empty'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'This task will be permanently removed. This cannot be undone.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Empty Trash').last);
        await tester.pumpAndSettle();
        await refreshed.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      expect(box.length, 1);
      expect(find.text('Trash is empty'), findsOneWidget);
    },
  );
  testWidgets(
    'confirmed swipe removes the task from home and calendar until restored',
    (tester) async {
      final now = DateTime.now();
      final item = task('Swipe task', dueDate: now, completed: true);
      await tester.runAsync(() => box.add(item));
      await tester.pumpWidget(const DailyFocusApp());
      await tester.pumpAndSettle();
      final cubit = tester
          .element(find.byType(DismissibleTaskCard))
          .read<TasksCubit>();
      await tester.runAsync(() async {
        final refreshed = cubit.stream.first;
        await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move to Trash').last);
        await tester.pumpAndSettle();
        await refreshed.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      expect(cubit.tasks, isEmpty);
      expect(cubit.trashedCount, 1);
      expect(find.text('All 0'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.calendar_month_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Swipe task'), findsNothing);
      expect(find.text('0 tasks'), findsOneWidget);
      final dots = tester.widgetList<Container>(find.byType(Container)).where((
        c,
      ) {
        final d = c.decoration;
        return d is BoxDecoration &&
            d.shape == BoxShape.circle &&
            (d.color == AppTheme.secondary ||
                d.color == AppTheme.onPrimaryContainer.withValues(alpha: .7));
      });
      expect(dots, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Trash').last);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final refreshed = cubit.stream.first;
        await tester.tap(find.text('Restore'));
        await refreshed.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.calendar_month_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Swipe task'), findsOneWidget);
      expect(box.values.single.isCompleted, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('home app bar fits 360 pixels', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DailyFocusApp());
    await tester.pumpAndSettle();
    expect(find.text('Daily Focus'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Undo snackbar times out after four seconds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTaskSnackBar(
                ScaffoldMessenger.of(context),
                'Moved "Focus" to Trash',
                onUndo: () {},
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.persist, isFalse);
    expect(snack.duration, const Duration(seconds: 4));
    expect(snack.dismissDirection, DismissDirection.down);
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3900));
    expect(find.text('Moved "Focus" to Trash'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Moved "Focus" to Trash'), findsNothing);
  });

  testWidgets('opening Trash clears the active home snackbar', (tester) async {
    final item = task('Navigation task');
    await tester.runAsync(() => box.add(item));
    await tester.pumpWidget(const DailyFocusApp());
    await tester.pumpAndSettle();
    final cubit = tester
        .element(find.byType(DismissibleTaskCard))
        .read<TasksCubit>();
    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to Trash').last);
      await tester.pumpAndSettle();
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    expect(find.text('Moved "Navigation task" to Trash'), findsOneWidget);
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Trash').last);
    await tester.pumpAndSettle();
    expect(find.text('Moved "Navigation task" to Trash'), findsNothing);
    expect(find.text('Navigation task'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(box.values.single.deletedAt, isNotNull);
  });

  testWidgets('Undo just before timeout restores the original task', (
    tester,
  ) async {
    final item = task('Late undo', deletedAt: DateTime.now());
    await tester.runAsync(() => box.add(item));
    final cubit = TasksCubit(TaskRepository(box: box));
    await tester.runAsync(cubit.fetchAllTasks);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTaskSnackBar(
                ScaffoldMessenger.of(context),
                'Moved "Late undo" to Trash',
                onUndo: () => cubit.restoreTaskById(item.id),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 3900));
    await tester.runAsync(() async {
      final refreshed = cubit.stream.first;
      await tester.tap(find.text('Undo'));
      await refreshed.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    expect(box.length, 1);
    expect(box.values.single, same(item));
    expect(item.deletedAt, isNull);
  });
}
