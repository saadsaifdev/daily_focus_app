import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:hive/hive.dart';

class TaskRepository {
  TaskRepository({Box<TaskModel>? box, DateTime Function()? clock})
    : _box = box ?? Hive.box<TaskModel>(kTaskBox),
      _clock = clock ?? DateTime.now;
  static const Duration trashRetentionDuration = Duration(days: 30);
  final Box<TaskModel> _box;
  final DateTime Function() _clock;
  DateTime get now => _clock();

  Future<List<TaskModel>> load({DateTime? now}) async {
    await purgeExpired(now: now);
    return getAll();
  }

  List<TaskModel> getAll() => _box.values.toList();
  Future<void> purgeExpired({DateTime? now}) async {
    final current = now ?? _clock();
    final expired = _box.values
        .where(
          (task) =>
              task.deletedAt != null &&
              !current.isBefore(task.deletedAt!.add(trashRetentionDuration)),
        )
        .toList();
    for (final task in expired) {
      final deletedAt = task.deletedAt;
      if (task.isInBox &&
          deletedAt != null &&
          !current.isBefore(deletedAt.add(trashRetentionDuration))) {
        await task.delete();
      }
    }
  }

  static int daysLeft(DateTime deletedAt, {DateTime? now}) {
    final remaining = deletedAt
        .add(trashRetentionDuration)
        .difference(now ?? DateTime.now());
    if (remaining <= Duration.zero) return 0;
    return (remaining.inMicroseconds + Duration.microsecondsPerDay - 1) ~/
        Duration.microsecondsPerDay;
  }

  Future<void> add(TaskModel task) async => _box.add(task);
  Future<void> save(TaskModel task) => task.save();
  Future<void> saveCompletionWithNext(TaskModel task, TaskModel next) async {
    if (!task.isInBox || task.box != _box) {
      throw StateError("Task is not in this box");
    }
    if (_box.containsKey(next.id)) throw StateError("Duplicate task id");
    await _box.putAll({task.key: task, next.id: next});
  }

  Future<void> delete(TaskModel task) => task.delete();
  Future<void> moveToTrash(TaskModel task, {DateTime? now}) async {
    if (!task.isInBox || task.deletedAt != null) return;
    task.deletedAt = now ?? _clock();
    try {
      await task.save();
    } catch (_) {
      task.deletedAt = null;
      rethrow;
    }
  }

  Future<bool> restoreById(String id) async {
    final matches = _box.values.where(
      (task) => task.id == id && task.deletedAt != null,
    );
    if (matches.isEmpty) return false;
    final task = matches.first;
    final old = task.deletedAt;
    task.deletedAt = null;
    try {
      await task.save();
    } catch (_) {
      task.deletedAt = old;
      rethrow;
    }
    return true;
  }

  Future<void> emptyTrash() async {
    final trashed = _box.values
        .where((task) => task.deletedAt != null)
        .toList();
    for (final task in trashed) {
      if (task.isInBox && task.deletedAt != null) await task.delete();
    }
  }
}
