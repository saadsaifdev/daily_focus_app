import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/tasks_view_body.dart';
import 'package:flutter/material.dart';

class TasksView extends StatelessWidget {
  const TasksView({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: const TasksViewBody(),
    floatingActionButton: FloatingActionButton(
      backgroundColor: kPrimaryContainer,
      foregroundColor: kCardBackgroundColor,
      shape: const CircleBorder(),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: kCardBackgroundColor,
        builder: (_) => const AddTaskBottomSheet(),
      ),
      child: const Icon(Icons.add, size: 28),
    ),
  );
}
