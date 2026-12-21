import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

part 'add_task_state.dart';

class AddTaskCubit extends Cubit<AddTaskState> {
  AddTaskCubit({required this.onTaskAdded}) : super(AddTaskInitial());

  final void Function() onTaskAdded;

  Future<void> addTask(TaskModel task) async {
    if (state is AddTaskLoading) return;

    emit(AddTaskLoading());
    try {
      var tasksBox = Hive.box<TaskModel>(kTaskBox);
      await tasksBox.add(task);
      onTaskAdded();
      if (!isClosed) emit(AddTaskSuccess(task));
    } catch (e) {
      if (!isClosed) emit(AddTaskFailure(e.toString()));
    }
  }
}
