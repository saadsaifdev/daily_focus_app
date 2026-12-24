import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_app_bar.dart';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/views/calendar_view.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/due_date_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('settings persist and invalid week start is rejected', () async {
    final dir = await Directory.systemTemp.createTemp('settings_test_');
    Hive.init(dir.path);
    final box = await Hive.openBox<dynamic>('settings_test');
    final settings = SettingsService(box: box);
    expect(settings.weekStartDay, DateTime.monday);
    expect(settings.calendarMonthView, false);
    await settings.setWeekStartDay(DateTime.saturday);
    await settings.setCalendarMonthView(true);
    final restored = SettingsService(box: box);
    expect(restored.weekStartDay, DateTime.saturday);
    expect(restored.calendarMonthView, true);
    expect(() => settings.setWeekStartDay(2), throwsArgumentError);
    settings.dispose();
    restored.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });
  testWidgets(
    'calendar tracks settings, navigates months and prefills selected date',
    (tester) async {
      late Directory dir;
      late TasksCubit cubit;
      await tester.runAsync(() async {
        dir = await Directory.systemTemp.createTemp('calendar_test_');
        Hive.init(dir.path);
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(TaskModelAdapter());
        }
        final box = await Hive.openBox<TaskModel>(kTaskBox);
        cubit = TasksCubit(TaskRepository(box: box));
        await cubit.fetchAllTasks();
      });
      final settings = SettingsService();
      await tester.pumpWidget(
        RepositoryProvider<SettingsHolder>.value(
          value: SettingsHolder(settings),
          child: BlocProvider<TasksCubit>.value(
            value: cubit,
            child: const MaterialApp(home: CalendarView()),
          ),
        ),
      );
      for (final entry in {
        DateTime.saturday: 'Sat',
        DateTime.sunday: 'Sun',
        DateTime.monday: 'Mon',
      }.entries) {
        await settings.setWeekStartDay(entry.key);
        await tester.pumpAndSettle();
        final weekdayTexts = tester
            .widgetList<Text>(find.byType(Text))
            .where(
              (t) => [
                'Sat',
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
              ].contains(t.data),
            )
            .toList();
        expect(weekdayTexts.first.data, entry.value);
      }
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(settings.calendarMonthView, isTrue);
      final now = DateTime.now();
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      final next = DateTime(now.year, now.month + 1, 1);
      expect(
        find.text(DateFormat('MMMM yyyy', 'en_US').format(next)),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      final due = tester
          .widget<DueDateSelector>(find.byType(DueDateSelector))
          .value!;
      expect(due.year, next.year);
      expect(due.month, next.month);
      expect(due.hour, 9);
      await tester.pumpWidget(const SizedBox());
      await cubit.close();
      settings.dispose();
      await tester.runAsync(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
    },
  );
  testWidgets('task card displays relative dates and overdue safely at 360px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026, 4, 8, 12);
    Widget card(DateTime? due, {bool completed = false, DateTime? deleted}) =>
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              title: 'Title',
              subtitle: '',
              time: '10:00 AM',
              isCompleted: completed,
              priority: 'HIGH',
              category: 'A long category label',
              dueDate: due,
              deletedAt: deleted,
              now: now,
              onDelete: () {},
              onToggle: () {},
              onCardTap: () {},
            ),
          ),
        );
    await tester.pumpWidget(card(DateTime(2026, 4, 8, 10)));
    expect(find.text('Today · 10:00 AM'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(card(DateTime(2026, 4, 9, 10)));
    expect(find.text('Tomorrow · 10:00 AM'), findsOneWidget);
    expect(find.text('Overdue'), findsNothing);
    await tester.pumpWidget(card(DateTime(2026, 4, 12, 10)));
    expect(find.text('Apr 12 · 10:00 AM'), findsOneWidget);
    await tester.pumpWidget(card(DateTime(2026, 4, 8, 10), completed: true));
    expect(find.text('Overdue'), findsNothing);
    await tester.pumpWidget(card(DateTime(2026, 4, 8, 10), deleted: now));
    expect(find.text('Overdue'), findsNothing);
    await tester.pumpWidget(card(null));
    expect(find.text('10:00 AM'), findsOneWidget);
  });
  testWidgets('month alignment and December 2026 to January 2027 navigation', (
    tester,
  ) async {
    late Directory dir;
    late TasksCubit cubit;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('calendar_boundary_');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(TaskModelAdapter());
      }
      final box = await Hive.openBox<TaskModel>(kTaskBox);
      cubit = TasksCubit(TaskRepository(box: box));
      await cubit.fetchAllTasks();
    });
    final settings = SettingsService();
    await settings.setCalendarMonthView(true);
    await tester.pumpWidget(
      RepositoryProvider<SettingsHolder>.value(
        value: SettingsHolder(settings),
        child: BlocProvider<TasksCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: CalendarView(initialDate: DateTime(2026, 12, 15)),
          ),
        ),
      ),
    );
    for (final start in [DateTime.saturday, DateTime.sunday, DateTime.monday]) {
      await settings.setWeekStartDay(start);
      await tester.pumpAndSettle();
      final first = DateTime(2026, 12, 1);
      final firstCell = first.subtract(
        Duration(days: (first.weekday - start + 7) % 7),
      );
      final gridStart = tester.getTopLeft(find.byKey(ValueKey(firstCell)));
      final dayOne = tester.getTopLeft(find.byKey(ValueKey(first)));
      final column = (first.weekday - start + 7) % 7;
      final second = tester.getTopLeft(
        find.byKey(ValueKey(firstCell.add(const Duration(days: 1)))),
      );
      expect(
        dayOne.dx,
        closeTo(gridStart.dx + column * (second.dx - gridStart.dx), .01),
      );
    }
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await cubit.close();
    settings.dispose();
    await tester.runAsync(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });
  testWidgets('home overflow menu fits and opens trash and settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CustomAppBar(
              title: 'Daily Focus',
              searchIcon: Icons.search,
              trashedCount: 2,
              onCalendarTap: () {},
              onSearchTap: () {},
              onTrashTap: () => selected = 'trash',
              onSettingsTap: () => selected = 'settings',
            ),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Calendar'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Trash (2)'), findsOneWidget);
    await tester.tap(find.text('Trash (2)'));
    await tester.pumpAndSettle();
    expect(selected, 'trash');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(selected, 'settings');
  });
}
