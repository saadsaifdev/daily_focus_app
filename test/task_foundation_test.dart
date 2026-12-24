import 'dart:io';

import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

// Writes the original seven-field format to exercise migration of existing data.
class LegacyTaskAdapter extends TypeAdapter<TaskModel> {
  LegacyTaskAdapter({this.withDates = false});

  final bool withDates;
  @override
  int get typeId => 0;

  @override
  TaskModel read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, TaskModel task) {
    writer
      ..writeByte(withDates ? 9 : 7)
      ..writeByte(0)
      ..write(task.id)
      ..writeByte(1)
      ..write(task.title)
      ..writeByte(2)
      ..write(task.subtitle)
      ..writeByte(3)
      ..write(task.priority)
      ..writeByte(4)
      ..write(task.category)
      ..writeByte(5)
      ..write(task.time)
      ..writeByte(6)
      ..write(task.isCompleted);
    if (withDates) {
      writer
        ..writeByte(7)
        ..write(task.dueDate)
        ..writeByte(8)
        ..write(task.createdAt);
    }
  }
}

void main() {
  test('legacy tasks remain readable and new dates persist', () async {
    final directory = await Directory.systemTemp.createTemp('focus_legacy_');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    Hive.registerAdapter(LegacyTaskAdapter());
    var box = await Hive.openBox<TaskModel>('legacy');
    await box.add(
      TaskModel(
        id: '1',
        title: 'Old',
        subtitle: 'Details',
        priority: 'HIGH',
        category: 'WORK',
        time: '5:20 PM',
      ),
    );
    await box.close();
    Hive.registerAdapter(TaskModelAdapter(), override: true);
    box = await Hive.openBox<TaskModel>('legacy');
    final task = box.values.single;
    expect(task.time, '5:20 PM');
    expect(task.dueDate, isNull);
    expect(task.createdAt, isNull);
    expect(task.deletedAt, isNull);
    task.dueDate = DateTime(2026, 3, 4);
    task.createdAt = DateTime(2026, 3, 1);
    await task.save();
    await box.close();
    box = await Hive.openBox<TaskModel>('legacy');
    expect(box.values.single.dueDate, DateTime(2026, 3, 4));
    expect(box.values.single.createdAt, DateTime(2026, 3, 1));
  });

  test(
    'nine-field records retain dates and default deletedAt to null',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'focus_legacy_dates_',
      );
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      Hive.init(directory.path);
      Hive.registerAdapter(LegacyTaskAdapter(withDates: true), override: true);
      var box = await Hive.openBox<TaskModel>('legacy_dates');
      await box.add(
        TaskModel(
          id: 'dated',
          title: 'Dated',
          subtitle: '',
          priority: 'LOW',
          category: 'WORK',
          time: '5:20 PM',
          dueDate: DateTime(2027, 1, 2),
          createdAt: DateTime(2026),
        ),
      );
      await box.close();
      Hive.registerAdapter(TaskModelAdapter(), override: true);
      box = await Hive.openBox<TaskModel>('legacy_dates');
      expect(box.values.single.deletedAt, isNull);
      expect(box.values.single.dueDate, DateTime(2027, 1, 2));
      expect(box.values.single.createdAt, DateTime(2026));
    },
  );

  test('task options safely parse known and unknown values', () {
    expect(TaskPriority.fromStoredString(' high '), TaskPriority.high);
    expect(TaskPriority.fromStoredString('unknown'), TaskPriority.medium);
    expect(TaskPriority.low.storedValue, 'LOW');
    expect(
      TaskStatusFilter.fromStoredString('COMPLETED'),
      TaskStatusFilter.completed,
    );
    expect(TaskStatusFilter.fromStoredString(null), TaskStatusFilter.all);
    expect(TaskSortOption.fromStoredString('dueDate'), TaskSortOption.dueDate);
    expect(TaskSortOption.fromStoredString('unknown'), TaskSortOption.newest);
  });
}
