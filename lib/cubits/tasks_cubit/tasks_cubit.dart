import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit() : super(TasksInitial());
  List<TaskModel>? tasks;

  void fetchAllTasks() {
    var tasksBox = Hive.box<TaskModel>(kTaskBox);
    tasks = tasksBox.values.toList();
    emit(TasksSuccess());
  }
}
