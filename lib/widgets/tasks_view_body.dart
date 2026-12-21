import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/cubits/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:daily_focus_app/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/widgets/bottom_action_row.dart';
import 'package:daily_focus_app/widgets/custom_app_bar.dart';
import 'package:daily_focus_app/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/widgets/focus_tasks_header.dart';
import 'package:daily_focus_app/widgets/progress_card.dart';
import 'package:daily_focus_app/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TasksViewBody extends StatefulWidget {
  const TasksViewBody({super.key});

  @override
  State<TasksViewBody> createState() => _TasksViewBodyState();
}

class _TasksViewBodyState extends State<TasksViewBody> {
  final Set<TaskModel> _updatingTasks = {};

  @override
  void initState() {
    super.initState();
    BlocProvider.of<TasksCubit>(context).fetchAllTasks();
  }

  void _openAddTaskSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTaskBottomSheet(),
    );
  }

  void _openEditTaskSheet(TaskModel taskToEdit) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditTaskBottomSheet(taskToEdit: taskToEdit),
    );
  }

  Future<void> _updateTask(TaskModel task, {required bool delete}) async {
    if (!_updatingTasks.add(task)) return;
    final tasksCubit = context.read<TasksCubit>();
    final wasCompleted = task.isCompleted;
    try {
      if (delete) {
        await task.delete();
      } else {
        task.isCompleted = !wasCompleted;
        await task.save();
      }
      if (!tasksCubit.isClosed) tasksCubit.fetchAllTasks();
    } catch (_) {
      if (!delete) task.isCompleted = wasCompleted;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not update task')));
      }
    } finally {
      _updatingTasks.remove(task);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kDefaultPadding),
        child: BlocBuilder<TasksCubit, TasksState>(
          builder: (context, state) {
            final List<TaskModel> tasks =
                BlocProvider.of<TasksCubit>(context).tasks ?? [];

            final int total = tasks.length;
            final int completed = tasks
                .where((task) => task.isCompleted)
                .length;

            return Column(
              children: [
                const CustomAppBar(
                  title: "Daily Focus",
                  searchIcon: Icons.search,
                ),
                const SizedBox(height: 24),

                ProgressCard(totalTasks: total, completedTasks: completed),

                const SizedBox(height: 24),
                FocusTasksHeader(pendingTasks: total - completed),
                const SizedBox(height: 16),

                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];

                      return TaskCard(
                        subtitle: task.subtitle,
                        title: task.title,
                        time: task.time,
                        isCompleted: task.isCompleted,
                        priority: task.priority,
                        category: task.category,
                        onDelete: () => _updateTask(task, delete: true),
                        onToggle: () => _updateTask(task, delete: false),
                        onCardTap: () => _openEditTaskSheet(task),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),
                BottomActionRow(onAddTap: _openAddTaskSheet),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      ),
    );
  }
}
