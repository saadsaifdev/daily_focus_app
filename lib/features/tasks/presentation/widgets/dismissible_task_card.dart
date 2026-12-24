import 'package:intl/intl.dart';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/confirm_delete_dialog.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/edit_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_snackbar.dart';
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
  Future<bool> _confirm() => confirmDeleteDialog(
    context,
    title: 'Move to Trash?',
    body:
        '"${widget.task.title}" will be moved to Trash and permanently deleted after 30 days.',
    action: 'Move to Trash',
  );
  Future<void> _move() async {
    if (removing) return;
    final cubit = context.read<TasksCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final route = ModalRoute.of(context);
    final task = widget.task;
    setState(() => removing = true);
    try {
      await cubit.moveTaskToTrash(task);
      if (route?.isCurrent != true) return;
      showTaskSnackBar(
        messenger,
        'Moved "${task.title}" to Trash',
        onUndo: () async {
          try {
            await cubit.restoreTaskById(task.id);
          } catch (_) {
            showTaskSnackBar(messenger, 'Could not restore task');
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => removing = false);
      showTaskSnackBar(messenger, 'Could not move task to Trash');
    }
  }

  Future<void> _trashTapped() async {
    if (await _confirm() && mounted) await _move();
  }

  Future<void> _toggle() async {
    if (updating) return;
    updating = true;
    final task = widget.task;
    final messenger = ScaffoldMessenger.of(context);
    final route = ModalRoute.of(context);
    try {
      final next = await context.read<TasksCubit>().toggleTask(task);
      if (next != null && route?.isCurrent == true) {
        showTaskSnackBar(
          messenger,
          'Scheduled next "${task.title}" for ${DateFormat('MMM d', 'en_US').format(next.dueDate!)}',
        );
      }
    } catch (_) {
      if (mounted) {
        showTaskSnackBar(
          ScaffoldMessenger.of(context),
          'Could not update task',
        );
      }
    } finally {
      updating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (removing) return const SizedBox.shrink();
    final t = widget.task;
    return ClipRRect(
      borderRadius: BorderRadius.circular(kCardBorderRadius),
      child: Dismissible(
        key: ValueKey(t.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirm(),
        onDismissed: (_) {
          _move();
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
          dueDate: t.dueDate,
          reminderEnabled: t.isReminderEnabled,
          deletedAt: t.deletedAt,
          subtasks: t.subtasks,
          repeat: t.repeat,
          isCompleted: t.isCompleted,
          priority: t.priority,
          category: t.category,
          onDelete: _trashTapped,
          onToggle: _toggle,
          onCardTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: kCardBackgroundColor,
            builder: (_) => EditTaskBottomSheet(taskToEdit: t),
          ),
        ),
      ),
    );
  }
}
