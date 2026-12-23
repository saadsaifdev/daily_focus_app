import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/bottom_action_row.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_app_bar.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/focus_tasks_header.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/progress_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_status_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TasksViewBody extends StatefulWidget {
  const TasksViewBody({super.key});

  @override
  State<TasksViewBody> createState() => _TasksViewBodyState();
}

class _TasksViewBodyState extends State<TasksViewBody> {
  final Set<TaskModel> _updatingTasks = {};
  final _searchController = TextEditingController();
  bool _searchOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openOrderSheet() {
    final cubit = context.read<TasksCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kCardBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kOutlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Sort by',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...TaskSortOption.values.map((option) {
                final active = cubit.sortOption == option;
                final icon = switch (option) {
                  TaskSortOption.newest => Icons.arrow_downward,
                  TaskSortOption.oldest => Icons.arrow_upward,
                  TaskSortOption.dueDate => Icons.event_outlined,
                  TaskSortOption.priority => Icons.flag_outlined,
                };
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Material(
                    color: active ? kCardActiveColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        icon,
                        color: active ? kPrimaryColor : kOnSurfaceVariant,
                        size: 21,
                      ),
                      title: Text(
                        taskSortLabel(option),
                        style: const TextStyle(color: kOnSurfaceColor),
                      ),
                      trailing: active
                          ? const Icon(Icons.check, color: kPrimaryContainer)
                          : null,
                      onTap: () {
                        cubit.updateSortOption(option);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    BlocProvider.of<TasksCubit>(context).fetchAllTasks();
  }

  void _openAddTaskSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCardBackgroundColor,
      builder: (context) => const AddTaskBottomSheet(),
    );
  }

  void _openEditTaskSheet(TaskModel taskToEdit) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCardBackgroundColor,
      builder: (context) => EditTaskBottomSheet(taskToEdit: taskToEdit),
    );
  }

  Future<void> _updateTask(TaskModel task, {required bool delete}) async {
    if (!_updatingTasks.add(task)) return;
    final tasksCubit = context.read<TasksCubit>();
    final wasCompleted = task.isCompleted;
    try {
      if (delete) {
        await tasksCubit.deleteTask(task);
      } else {
        task.isCompleted = !wasCompleted;
        await tasksCubit.saveTask(task);
      }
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

            final cubit = context.read<TasksCubit>();
            final visibleTasks = cubit.visibleTasks;
            if (_searchController.text != cubit.searchQuery) {
              _searchController.value = TextEditingValue(
                text: cubit.searchQuery,
                selection: TextSelection.collapsed(
                  offset: cubit.searchQuery.length,
                ),
              );
            }
            final int total = tasks.length;
            final int completed = tasks
                .where((task) => task.isCompleted)
                .length;

            return Column(
              children: [
                if (_searchOpen)
                  Container(
                    decoration: BoxDecoration(
                      color: kSurfaceLowestColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: kSurfaceLowestColor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              hintText: 'Search tasks',
                              hintStyle: const TextStyle(
                                color: kOnSurfaceVariant,
                              ),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: kOnSurfaceVariant,
                              ),
                              suffixIcon: cubit.searchQuery.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: kOnSurfaceVariant,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        cubit.updateSearchQuery('');
                                      },
                                    ),
                            ),
                            onChanged: cubit.updateSearchQuery,
                          ),
                        ),
                        TextButton(
                          child: const Text(
                            'Cancel',
                            style: TextStyle(color: kPrimaryColor),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            cubit.updateSearchQuery('');
                            setState(() => _searchOpen = false);
                          },
                        ),
                      ],
                    ),
                  )
                else
                  CustomAppBar(
                    title: "Daily Focus",
                    searchIcon: Icons.search,
                    onSearchTap: () => setState(() => _searchOpen = true),
                  ),
                const SizedBox(height: 24),

                ProgressCard(totalTasks: total, completedTasks: completed),

                const SizedBox(height: 24),
                FocusTasksHeader(
                  sortOption: cubit.sortOption,
                  onOrderTap: _openOrderSheet,
                ),
                const SizedBox(height: 12),
                TaskStatusControl(
                  selected: cubit.statusFilter,
                  total: total,
                  completed: completed,
                  onSelected: cubit.updateStatusFilter,
                ),
                const SizedBox(height: 16),

                Expanded(
                  child: tasks.isEmpty
                      ? const Center(
                          child: Text(
                            'No tasks yet',
                            style: TextStyle(color: kOnSurfaceVariant),
                          ),
                        )
                      : visibleTasks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'No tasks match your search or filters',
                                style: TextStyle(color: kOnSurfaceVariant),
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: cubit.resetFilters,
                                child: const Text('Reset filters'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: visibleTasks.length,
                          itemBuilder: (context, index) {
                            final task = visibleTasks[index];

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
