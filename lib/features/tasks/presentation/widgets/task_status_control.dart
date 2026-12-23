import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_options.dart';
import 'package:flutter/material.dart';

class TaskStatusControl extends StatelessWidget {
  const TaskStatusControl({
    super.key,
    required this.selected,
    required this.total,
    required this.completed,
    required this.onSelected,
  });

  final TaskStatusFilter selected;
  final int total;
  final int completed;
  final ValueChanged<TaskStatusFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final options = TaskStatusFilter.values;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kSurfaceLowestColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: Alignment(-1 + selected.index.toDouble(), 0),
              child: Container(
                width: constraints.maxWidth / 3,
                decoration: BoxDecoration(
                  color: kCardActiveColor,
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
            Row(
              children: options.map((option) {
                final label = switch (option) {
                  TaskStatusFilter.all => 'All $total',
                  TaskStatusFilter.pending => 'Active ${total - completed}',
                  TaskStatusFilter.completed => 'Done $completed',
                };
                final active = selected == option;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: active,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () => onSelected(option),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              maxLines: 1,
                              style: TextStyle(
                                color: active
                                    ? kPrimaryColor
                                    : kOnSurfaceVariant,
                                fontSize: 13,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
