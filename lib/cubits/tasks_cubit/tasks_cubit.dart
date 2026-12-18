import 'package:bloc/bloc.dart';
import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:hive/hive.dart';
import 'package:meta/meta.dart';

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
