import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/simple_bloc_observer.dart';
import 'package:daily_focus_app/features/tasks/presentation/views/tasks_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  Bloc.observer = SimpleBlocObserver();

  Hive.registerAdapter(TaskModelAdapter());
  await Hive.openBox<TaskModel>(kTaskBox);
  runApp(const DailyFocusApp());
}

class DailyFocusApp extends StatelessWidget {
  const DailyFocusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TasksCubit(TaskRepository()),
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
