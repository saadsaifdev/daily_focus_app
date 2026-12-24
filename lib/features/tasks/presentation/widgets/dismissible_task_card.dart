import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DismissibleTaskCard extends StatefulWidget {
  const DismissibleTaskCard({super.key, required this.task});
  final TaskModel task;
  @override
  State<DismissibleTaskCard> createState() => _DismissibleTaskCardState();
}

class _DismissibleTaskCardState extends State<DismissibleTaskCard> {
  bool removing = false;
  bool updating = false;
  TaskModel _snapshot() {
    final t = widget.task;
    return TaskModel(
      id: t.id,
      title: t.title,
      subtitle: t.subtitle,
      priority: t.priority,
      category: t.category,
      time: t.time,
      isCompleted: t.isCompleted,
      dueDate: t.dueDate,
      createdAt: t.createdAt,
    );
  }

  Future<void> _delete() async {
    if (removing) return;
    final copy = _snapshot();
    final cubit = context.read<TasksCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => removing = true);
    try {
      await cubit.deleteTask(widget.task);
      if (!messenger.mounted) return;
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.delete_outline,
                size: 20,
                color: AppTheme.onSurfaceVariant,
              ),
              SizedBox(width: 12),
              Text('Task deleted'),
            ],
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: AppTheme.primary,
            onPressed: () async {
              try {
                await cubit.restoreTask(copy);
              } catch (_) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Could not restore task')),
                );
              }
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => removing = false);
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not delete task')),
        );
      }
    }
  }

  Future<void> _toggle() async {
    if (updating) return;
    updating = true;
    final task = widget.task;
    final old = task.isCompleted;
    task.isCompleted = !old;
    try {
      await context.read<TasksCubit>().saveTask(task);
    } catch (_) {
      task.isCompleted = old;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not update task')));
      }
    } finally {
      updating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (removing) return const SizedBox.shrink();
    final t = widget.task;
    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        _delete();
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppTheme.errorContainer,
          borderRadius: BorderRadius.circular(kCardBorderRadius),
        ),
        child: const Icon(
          Icons.delete_rounded,
          size: 24,
          color: AppTheme.onErrorContainer,
        ),
      ),
      child: TaskCard(
        title: t.title,
        subtitle: t.subtitle,
        time: t.time,
        isCompleted: t.isCompleted,
        priority: t.priority,
        category: t.category,
        onDelete: _delete,
        onToggle: _toggle,
        onCardTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: kCardBackgroundColor,
          builder: (_) => EditTaskBottomSheet(taskToEdit: t),
        ),
      ),
    );
  }
}
