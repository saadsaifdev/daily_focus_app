import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:flutter/material.dart';

String taskSortLabel(TaskSortOption option) => switch (option) {
  TaskSortOption.newest => 'Newest',
  TaskSortOption.oldest => 'Oldest',
  TaskSortOption.dueDate => 'Due date',
  TaskSortOption.priority => 'Priority',
};

class FocusTasksHeader extends StatelessWidget {
  const FocusTasksHeader({
    super.key,
    required this.sortOption,
    required this.onOrderTap,
  });

  final TaskSortOption sortOption;
  final VoidCallback onOrderTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Focus Tasks',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Material(
          color: kCardActiveColor,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onOrderTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.swap_vert, color: kPrimaryColor, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    taskSortLabel(sortOption),
                    style: const TextStyle(
                      color: kOnSurfaceVariant,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
