import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/cubits/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:daily_focus_app/simple_bloc_observer.dart';
import 'package:daily_focus_app/views/tasks_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = SimpleBlocObserver();
  await Hive.initFlutter();

  Hive.registerAdapter(TaskModelAdapter());
  await Hive.openBox<TaskModel>(kTaskBox);
  runApp(const DailyFocusApp());
}

class DailyFocusApp extends StatelessWidget {
  const DailyFocusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [BlocProvider(create: (context) => AddTaskCubit())],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: kBackgroundColor,
        ),
        home: const TasksView(),
      ),
    );
  }
}
