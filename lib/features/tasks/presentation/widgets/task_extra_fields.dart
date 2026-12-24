import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:flutter/material.dart';

class TaskExtraFields extends StatefulWidget {
  const TaskExtraFields({
    super.key,
    required this.dueDate,
    required this.repeat,
    required this.subtasks,
    required this.onRepeatChanged,
    required this.onSubtasksChanged,
    this.reminderEnabled = false,
    this.onReminderChanged,
    this.requestReminderPermission,
  });
  final bool reminderEnabled;
  final ValueChanged<bool>? onReminderChanged;
  final Future<bool> Function()? requestReminderPermission;
  final DateTime? dueDate;
  final TaskRepeatRule repeat;
  final List<SubtaskItem> subtasks;
  final ValueChanged<TaskRepeatRule> onRepeatChanged;
  final ValueChanged<List<SubtaskItem>> onSubtasksChanged;
  @override
  State<TaskExtraFields> createState() => _TaskExtraFieldsState();
}

class _TaskExtraFieldsState extends State<TaskExtraFields> {
  final controller = TextEditingController();
  bool requesting = false;
  Future<void> changeReminder(bool value) async {
    if (!value) {
      widget.onReminderChanged?.call(false);
      return;
    }
    setState(() => requesting = true);
    bool granted = false;
    try {
      granted = await widget.requestReminderPermission?.call() ?? false;
    } catch (_) {}
    if (!mounted) return;
    setState(() => requesting = false);
    if (granted && widget.dueDate != null) {
      widget.onReminderChanged?.call(true);
    } else if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Notification permission denied")),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void add() {
    final title = controller.text.trim();
    if (title.isEmpty) return;
    widget.onSubtasksChanged([
      ...widget.subtasks,
      SubtaskItem(id: newTaskItemId(), title: title),
    ]);
    controller.clear();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Remind me'),
        value: widget.reminderEnabled,
        onChanged:
            widget.dueDate == null ||
                requesting ||
                widget.onReminderChanged == null
            ? null
            : changeReminder,
      ),
      if (widget.dueDate == null)
        const Text(
          'Select a due date and time to enable a reminder',
          style: TextStyle(color: AppTheme.outline, fontSize: 12),
        ),
      if (widget.dueDate != null && !widget.dueDate!.isAfter(DateTime.now()))
        const Text(
          'Set a future date and time for the reminder to fire',
          style: TextStyle(color: AppTheme.outline, fontSize: 12),
        ),
      const SizedBox(height: 20),
      const Text(
        'REPEAT',
        style: TextStyle(
          color: AppTheme.outline,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      Wrap(
        spacing: 6,
        children: [
          for (final rule in TaskRepeatRule.values)
            ChoiceChip(
              selectedColor: AppTheme.primaryContainer,
              backgroundColor: AppTheme.surfaceHigh,
              checkmarkColor: AppTheme.onPrimaryContainer,
              labelStyle: TextStyle(
                color: widget.repeat == rule
                    ? AppTheme.onPrimaryContainer
                    : AppTheme.onSurfaceVariant,
              ),
              label: Text(rule.label),
              selected: widget.repeat == rule,
              onSelected: widget.dueDate == null && rule != TaskRepeatRule.none
                  ? null
                  : (_) => widget.onRepeatChanged(rule),
            ),
        ],
      ),
      if (widget.dueDate == null)
        const Text(
          'Set a due date to repeat',
          style: TextStyle(color: AppTheme.outline, fontSize: 12),
        ),
      const SizedBox(height: 16),
      const Text(
        'SUBTASKS',
        style: TextStyle(
          color: AppTheme.outline,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'Add a subtask'),
              onSubmitted: (_) => add(),
            ),
          ),
          IconButton(
            tooltip: 'Add subtask',
            onPressed: add,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      for (final item in widget.subtasks)
        Row(
          key: ValueKey(item.id),
          children: [
            Checkbox(
              value: item.isCompleted,
              onChanged: (value) => widget.onSubtasksChanged([
                for (final subtask in widget.subtasks)
                  if (subtask.id == item.id)
                    SubtaskItem(
                      id: item.id,
                      title: item.title,
                      isCompleted: value ?? false,
                    )
                  else
                    subtask,
              ]),
            ),
            Expanded(child: Text(item.title)),
            IconButton(
              tooltip: 'Remove subtask',
              onPressed: () => widget.onSubtasksChanged(
                widget.subtasks
                    .where((subtask) => subtask.id != item.id)
                    .toList(),
              ),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
    ],
  );
}
