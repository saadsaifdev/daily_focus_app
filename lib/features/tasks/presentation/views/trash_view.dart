import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/data/repositories/task_repository.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/confirm_delete_dialog.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TrashView extends StatefulWidget {
  const TrashView({super.key});

  @override
  State<TrashView> createState() => _TrashViewState();
}

class _TrashViewState extends State<TrashView> {
  bool _clearedOnOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_clearedOnOpen) return;
    _clearedOnOpen = true;
    final messenger = ScaffoldMessenger.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && messenger.mounted) messenger.clearSnackBars();
    });
  }

  Future<void> _restore(BuildContext context, TaskModel task) async {
    final cubit = context.read<TasksCubit>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final restored = await cubit.restoreTaskById(task.id);
      if (restored) showTaskSnackBar(messenger, 'Restored "${task.title}"');
    } catch (_) {
      showTaskSnackBar(messenger, 'Could not restore task');
    }
  }

  Future<void> _delete(BuildContext context, TaskModel task) async {
    final cubit = context.read<TasksCubit>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete permanently?',
      body:
          '"${task.title}" will be permanently removed. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    try {
      await cubit.permanentlyDeleteTask(task);
      showTaskSnackBar(messenger, 'Deleted "${task.title}"');
    } catch (_) {
      showTaskSnackBar(messenger, 'Could not delete task');
    }
  }

  Future<void> _empty(BuildContext context, int count) async {
    final cubit = context.read<TasksCubit>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Empty Trash?',
      body: count == 1
          ? 'This task will be permanently removed. This cannot be undone.'
          : 'All $count tasks in Trash will be permanently removed. This cannot be undone.',
      action: 'Empty Trash',
    );
    if (!confirmed) return;
    try {
      await cubit.emptyTrash();
      showTaskSnackBar(messenger, 'Trash emptied');
    } catch (_) {
      showTaskSnackBar(messenger, 'Could not empty Trash');
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<TasksCubit, TasksState>(
    builder: (context, state) {
      final cubit = context.read<TasksCubit>();
      final tasks = cubit.trashedTasks;
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.surfaceLow,
          title: const Text(
            'Trash',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          actions: [
            if (tasks.isNotEmpty)
              TextButton(
                onPressed: () => _empty(context, tasks.length),
                child: const Text(
                  'Empty',
                  style: TextStyle(color: AppTheme.error),
                ),
              ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppTheme.primary, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Trash is permanently deleted after 30 days.',
                        style: TextStyle(color: AppTheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: tasks.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 36,
                              color: AppTheme.outline,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Trash is empty',
                              style: TextStyle(
                                fontSize: 18,
                                color: AppTheme.onSurface,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Deleted tasks will appear here.',
                              style: TextStyle(
                                color: AppTheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: tasks.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _TrashCard(
                          task: tasks[index],
                          now: cubit.repository.now,
                          onRestore: () => _restore(context, tasks[index]),
                          onDelete: () => _delete(context, tasks[index]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _TrashCard extends StatelessWidget {
  const _TrashCard({
    required this.task,
    required this.now,
    required this.onRestore,
    required this.onDelete,
  });
  final TaskModel task;
  final DateTime now;
  final VoidCallback onRestore, onDelete;
  @override
  Widget build(BuildContext context) {
    final days = TaskRepository.daysLeft(task.deletedAt!, now: now);
    final expires = task.deletedAt!.add(TaskRepository.trashRetentionDuration);
    final countdown = days == 0 || DateUtils.isSameDay(expires, now)
        ? 'Deletes today'
        : '$days ${days == 1 ? 'day' : 'days'} left';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.outlineVariant.withValues(alpha: .4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.title,
            style: const TextStyle(
              color: AppTheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (task.subtitle.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              task.subtitle,
              style: const TextStyle(color: AppTheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final text in [task.priority, task.category, task.time])
                if (text.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            countdown,
            style: const TextStyle(
              color: AppTheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onRestore,
                child: const Text(
                  'Restore',
                  style: TextStyle(color: AppTheme.primary),
                ),
              ),
              TextButton(
                onPressed: onDelete,
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
