import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'add_task_state.dart';

class AddTaskCubit extends Cubit<AddTaskState> {
  AddTaskCubit({
    required this.repository,
    required this.onTaskAdded,
    this.onTaskPersisted,
  }) : super(AddTaskInitial());

  final Future<void> Function(TaskModel)? onTaskPersisted;
  final TaskRepository repository;
  final Future<void> Function() onTaskAdded;

  Future<void> addTask(TaskModel task) async {
    if (state is AddTaskLoading) return;

    emit(AddTaskLoading());
    try {
      await repository.add(task);
      await onTaskPersisted?.call(task);
      await onTaskAdded();
      if (!isClosed) emit(AddTaskSuccess(task));
    } catch (e) {
      if (!isClosed) emit(AddTaskFailure(e.toString()));
    }
  }
}
