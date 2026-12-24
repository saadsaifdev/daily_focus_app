import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.isCompleted,
    required this.priority,
    required this.category,
    required this.onDelete,
    required this.onToggle,
    required this.onCardTap,
    this.dueDate,
    this.now,
    this.deletedAt,
    this.subtasks = const [],
    this.repeat = TaskRepeatRule.none,
    this.reminderEnabled = false,
  });

  final DateTime? dueDate, now, deletedAt;
  final List<SubtaskItem> subtasks;
  final TaskRepeatRule repeat;
  final bool reminderEnabled;
  final String title;
  final String subtitle;
  final String time;
  final bool isCompleted;
  final String priority;
  final String category;
  final VoidCallback onDelete;
  final VoidCallback onToggle;
  final VoidCallback onCardTap;

  @override
  Widget build(BuildContext context) {
    final current = now ?? DateTime.now();
    final overdue =
        dueDate != null &&
        deletedAt == null &&
        !isCompleted &&
        dueDate!.isBefore(current);
    String dateLabel = "";
    if (dueDate != null) {
      final date = DateUtils.dateOnly(dueDate!);
      final today = DateUtils.dateOnly(current);
      dateLabel = date == today
          ? "Today"
          : date == DateTime(today.year, today.month, today.day + 1)
          ? "Tomorrow"
          : DateFormat(
              dueDate!.year == current.year ? "MMM d" : "MMM d, y",
              "en_US",
            ).format(dueDate!);
    }
    final timeColor = overdue ? const Color(0xFFFFB4AB) : Colors.grey.shade500;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? const Color(0xFF00A572)
                    : Colors.white.withValues(alpha: 0.1),
              ),
              child: isCompleted
                  ? const Icon(Icons.check, size: 16, color: Colors.black)
                  : null,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: GestureDetector(
              onTap: onCardTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isCompleted ? Colors.grey : Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: Colors.grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: isCompleted
                            ? Colors.grey.shade600
                            : Colors.grey.shade400,
                        fontSize: 13,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor: Colors.grey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(Icons.access_time, size: 13, color: timeColor),
                      Text(
                        dueDate == null ? time : "$dateLabel · $time",
                        style: TextStyle(color: timeColor, fontSize: 12),
                      ),
                      if (overdue)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF93000A,
                            ).withValues(alpha: .4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "Overdue",
                            style: TextStyle(
                              color: Color(0xFFFFB4AB),
                              fontSize: 10,
                            ),
                          ),
                        ),
                      if (reminderEnabled &&
                          !isCompleted &&
                          deletedAt == null &&
                          dueDate != null)
                        const Icon(
                          Icons.notifications_active_outlined,
                          size: 14,
                          color: Color(0xFFC7C4D7),
                        ),
                      if (subtasks.isNotEmpty)
                        _metadataChip(
                          Icons.checklist_rounded,
                          '${subtasks.where((item) => item.isCompleted).length}/${subtasks.length}',
                        ),
                      if (repeat != TaskRepeatRule.none)
                        _metadataChip(Icons.repeat_rounded, repeat.label),
                      if (priority.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _getPriorityBgColor(priority),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            priority,
                            style: TextStyle(
                              color: _getPriorityTextColor(priority),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          GestureDetector(
            onTap: onDelete,
            child: Icon(
              Icons.delete_outline,
              color: Colors.grey.shade600,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metadataChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.grey.shade400),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
        ),
      ],
    ),
  );

  Color _getPriorityBgColor(String priority) {
    switch (priority.toUpperCase()) {
      case 'HIGH':
        return const Color(0xFF93000A).withValues(alpha: 0.4);
      case 'MEDIUM':
        return const Color(0xFF00A572).withValues(alpha: 0.3);
      case 'LOW':
        return Colors.white.withValues(alpha: 0.1);
      default:
        return Colors.transparent;
    }
  }

  Color _getPriorityTextColor(String priority) {
    switch (priority.toUpperCase()) {
      case 'HIGH':
        return const Color(0xFFFFB4AB);
      case 'MEDIUM':
        return const Color(0xFF4EDEA3);
      case 'LOW':
        return Colors.grey;
      default:
        return Colors.white;
    }
  }
}
