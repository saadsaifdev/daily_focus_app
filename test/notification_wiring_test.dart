import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/due_date_selector.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'dart:io';
import 'package:daily_focus_app/core/services/notification_service.dart';
import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/views/settings_view.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_extra_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class LegacyReminderWriter extends TypeAdapter<TaskModel> {
  LegacyReminderWriter(this.count);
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
      task.encodedSubtasks,
    ];
    writer.writeByte(count);
    for (var i = 0; i < count; i++) {
      writer.writeByte(i);
      writer.write(fields[i]);
    }
  }
}

class FakeNotifications implements NotificationService {
  bool permission = true;
  int requests = 0, canceledAll = 0, reconciled = 0;
  final scheduled = <String>[];
  final canceled = <String>[];
  @override
  Future<void> init({void Function(String taskId)? onNotificationTap}) async {}
  @override
  Future<bool> requestPermissions() async {
    requests++;
    return permission;
  }

  @override
  Future<void> scheduleTaskReminder(TaskModel task) async {
    scheduled.add(task.id);
  }

  @override
  Future<void> cancelTaskReminder(String id) async {
    canceled.add(id);
  }

  @override
  Future<void> cancelAll() async {
    canceledAll++;
  }

  @override
  Future<void> rescheduleActiveTasks(
    Iterable<TaskModel> tasks, {
    bool notificationsEnabled = true,
  }) async {
    reconciled++;
  }
}

TaskModel makeTask({
  String id = 'one',
  bool reminder = true,
  DateTime? due,
  String? repeat,
}) => TaskModel(
  id: id,
  title: 'Focus',
  subtitle: '',
  priority: 'HIGH',
  category: 'WORK',
  time: '9:00 AM',
  dueDate: due ?? DateTime(2035, 1, 31, 9),
  reminderEnabled: reminder,
  repeatRule: repeat,
);

void main() {
  late Directory dir;
  late Box<TaskModel> box;
  late FakeNotifications fake;
  late SettingsService settings;
  late TasksCubit cubit;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('notification_wiring_');
    Hive.init(dir.path);
    Hive.registerAdapter(TaskModelAdapter(), override: true);
    box = await Hive.openBox<TaskModel>('tasks');
    fake = FakeNotifications();
    settings = SettingsService();
    cubit = TasksCubit(
      TaskRepository(box: box, clock: () => DateTime(2030)),
      notifications: fake,
      settings: settings,
    );
  });
  tearDown(() async {
    await cubit.close();
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  for (final count in [7, 9, 10, 11]) {
    test('legacy $count-field records default reminders off', () async {
      await box.close();
      Hive.registerAdapter(LegacyReminderWriter(count), override: true);
      box = await Hive.openBox<TaskModel>('legacy');
      await box.add(makeTask());
      await box.close();
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      box = await Hive.openBox<TaskModel>('legacy');
      expect(box.values.single.reminderEnabled, isNull);
      expect(box.values.single.isReminderEnabled, isFalse);
    });
  }
  test('adding an active reminder schedules after persistence', () async {
    final add = AddTaskCubit(
      repository: cubit.repository,
      onTaskAdded: cubit.fetchAllTasks,
      onTaskPersisted: cubit.syncReminder,
    );
    await add.addTask(makeTask());
    expect(fake.scheduled, contains('one'));
    expect(box.length, 1);
    await add.close();
  });
  test(
    'edits, completion, trash, restore, and permanent deletion synchronize',
    () async {
      final task = makeTask();
      await box.add(task);
      await cubit.syncReminder(task);
      expect(fake.scheduled, contains('one'));
      task.dueDate = null;
      await cubit.saveTask(task);
      expect(fake.canceled, contains('one'));
      task.dueDate = DateTime(2035);
      await cubit.saveTask(task);
      await cubit.toggleTask(task);
      expect(task.isCompleted, isTrue);
      expect(fake.canceled.last, 'one');
      await cubit.toggleTask(task);
      expect(fake.scheduled.last, 'one');
      await cubit.moveTaskToTrash(task);
      expect(fake.canceled.last, 'one');
      expect(await cubit.restoreTaskById('one'), isTrue);
      expect(fake.scheduled.last, 'one');
      await cubit.moveTaskToTrash(task);
      await cubit.permanentlyDeleteTask(task);
      expect(fake.canceled.last, 'one');
    },
  );
  test(
    'restore of completed or past tasks and global off cancels reminders',
    () async {
      final completed = makeTask(id: 'done')..isCompleted = true;
      final past = makeTask(id: 'past', due: DateTime(2020));
      await box.addAll([completed, past]);
      await cubit.moveTaskToTrash(completed);
      await cubit.moveTaskToTrash(past);
      await cubit.restoreTaskById('done');
      await cubit.restoreTaskById('past');
      expect(fake.scheduled, isNot(contains('done')));
      expect(fake.scheduled, isNot(contains('past')));
      await settings.setNotificationsEnabled(false);
      final valid = makeTask(id: 'disabled');
      await box.add(valid);
      await cubit.syncReminder(valid);
      expect(fake.canceled, contains('disabled'));
    },
  );
  test('recurrence copies flag and schedules next task', () async {
    final task = makeTask(repeat: 'monthly');
    await box.add(task);
    final next = await cubit.toggleTask(task);
    expect(fake.canceled, contains(task.id));
    expect(next!.isReminderEnabled, isTrue);
    expect(fake.scheduled, contains(next.id));
  });
  test('reminder flag persists on reopen and defaults to false', () async {
    await box.add(makeTask());
    await box.close();
    box = await Hive.openBox<TaskModel>('tasks');
    expect(box.values.single.isReminderEnabled, isTrue);
    expect(
      makeTask().copyWith(reminderEnabled: null).isReminderEnabled,
      isFalse,
    );
  });
  testWidgets('settings disables and re-enables only after permission', (
    tester,
  ) async {
    await tester.pumpWidget(
      RepositoryProvider<SettingsHolder>.value(
        value: SettingsHolder(settings),
        child: BlocProvider<TasksCubit>.value(
          value: cubit,
          child: const MaterialApp(home: SettingsView()),
        ),
      ),
    );
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(settings.notificationsEnabled, isFalse);
    expect(fake.canceledAll, 1);
    fake.permission = false;
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(settings.notificationsEnabled, isFalse);
    expect(find.text('Notification permission denied'), findsOneWidget);
    fake.permission = true;
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(settings.notificationsEnabled, isTrue);
    expect(fake.reconciled, 1);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'reminder switch is disabled without due date and rejects denied permission',
    (tester) async {
      var enabled = false;
      DateTime? due;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  TextButton(
                    onPressed: () => setState(() => due = DateTime(2035)),
                    child: const Text('Set date'),
                  ),
                  TaskExtraFields(
                    dueDate: due,
                    repeat: TaskRepeatRule.none,
                    subtasks: const [],
                    onRepeatChanged: (_) {},
                    onSubtasksChanged: (_) {},
                    reminderEnabled: enabled,
                    onReminderChanged: (v) => setState(() => enabled = v),
                    requestReminderPermission: fake.requestPermissions,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        find.text('Select a due date and time to enable a reminder'),
        findsOneWidget,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      await tester.tap(find.text('Set date'));
      await tester.pump();
      fake.permission = false;
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(enabled, isFalse);
      expect(find.text('Notification permission denied'), findsOneWidget);
    },
  );
  testWidgets('clearing the due date switches off the sheet reminder', (
    tester,
  ) async {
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
                  builder: (_) =>
                      AddTaskBottomSheet(initialDueDate: DateTime(2035)),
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
    final toggle = find.byType(SwitchListTile);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    final selector = find.byType(DueDateSelector);
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: selector, matching: find.byIcon(Icons.close_rounded)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('reminder bell fits and hides for completed or undated tasks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget card({bool completed = false, DateTime? due}) => MaterialApp(
      home: Scaffold(
        body: TaskCard(
          title: 'Task',
          subtitle: '',
          time: '9:00 AM',
          priority: 'HIGH',
          category: 'WORK',
          isCompleted: completed,
          dueDate: due,
          reminderEnabled: true,
          onDelete: () {},
          onToggle: () {},
          onCardTap: () {},
        ),
      ),
    );
    await tester.pumpWidget(card(due: DateTime(2035)));
    expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(card(completed: true, due: DateTime(2035)));
    expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);
    await tester.pumpWidget(card());
    expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);
  });
}
