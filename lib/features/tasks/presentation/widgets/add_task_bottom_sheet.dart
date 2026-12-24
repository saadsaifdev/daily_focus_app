import 'package:daily_focus_app/features/tasks/presentation/widgets/task_sheet_handle.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AddTaskBottomSheet extends StatelessWidget {
  const AddTaskBottomSheet({super.key, this.initialDueDate});
  final DateTime? initialDueDate;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: BlocProvider(
          create: (context) {
            final tasksCubit = context.read<TasksCubit>();
            return AddTaskCubit(
              repository: tasksCubit.repository,
              onTaskPersisted: tasksCubit.syncReminder,
              onTaskAdded: () async {
                if (!tasksCubit.isClosed) await tasksCubit.fetchAllTasks();
              },
            );
          },
          child: BlocListener<AddTaskCubit, AddTaskState>(
            listener: (context, state) {
              if (state is AddTaskFailure) {
                debugPrint('Failed to add task: ${state.errMessage}');
              }
              if (state is AddTaskSuccess &&
                  ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context, state.task);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TaskSheetHandle(),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: AddTaskForm(initialDueDate: initialDueDate),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
