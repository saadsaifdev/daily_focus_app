import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:hive/hive.dart';

class TaskRepository {
  TaskRepository({Box<TaskModel>? box})
    : _box = box ?? Hive.box<TaskModel>(kTaskBox);

  final Box<TaskModel> _box;

  List<TaskModel> getAll() => _box.values.toList();

  Future<void> add(TaskModel task) async => _box.add(task);

  Future<void> save(TaskModel task) => task.save();

  Future<void> delete(TaskModel task) => task.delete();
}
