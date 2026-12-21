import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this.repository) : super(TasksInitial());
  final TaskRepository repository;
  List<TaskModel>? tasks;

  void fetchAllTasks() {
    tasks = repository.getAll();
    emit(TasksSuccess());
  }

  Future<void> saveTask(TaskModel task) async {
    await repository.save(task);
    if (!isClosed) fetchAllTasks();
  }

  Future<void> deleteTask(TaskModel task) async {
    await repository.delete(task);
    if (!isClosed) fetchAllTasks();
  }
}
