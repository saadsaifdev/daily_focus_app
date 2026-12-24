import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/dismissible_task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  DateTime shift(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);
  bool sameDay(DateTime? a, DateTime b) =>
      a != null && DateUtils.isSameDay(a, b);
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: AppTheme.surfaceLow,
      title: const Text(
        'Calendar',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppTheme.onSurface,
        ),
      ),
      actions: [
        Container(
          width: 36,
          height: 36,
          margin: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer.withValues(alpha: .2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.calendar_month_rounded,
            color: AppTheme.primary,
            size: 20,
          ),
        ),
      ],
    ),
    body: BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final tasks = context.read<TasksCubit>().tasks ?? <TaskModel>[];
        final dayTasks = tasks
            .where((task) => sameDay(task.dueDate, selected))
            .toList();
        final monday = shift(selected, 1 - selected.weekday);
        final today = DateUtils.dateOnly(DateTime.now());
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy', 'en_US').format(selected),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous week',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        setState(() => selected = shift(selected, -7)),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    tooltip: 'Next week',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        setState(() => selected = shift(selected, 7)),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => selected = today),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppTheme.surfaceContainer,
                      foregroundColor: AppTheme.primary,
                      side: BorderSide(
                        color: AppTheme.outlineVariant.withValues(alpha: .5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.outlineVariant.withValues(alpha: .3),
                  ),
                ),
                child: Row(
                  children: List.generate(7, (index) {
                    final date = shift(monday, index);
                    final active = sameDay(date, selected);
                    final matching = tasks.where(
                      (t) => sameDay(t.dueDate, date),
                    );
                    final pending = matching.any((t) => !t.isCompleted);
                    final completed = matching.any((t) => t.isCompleted);
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 6 ? 0 : 4),
                        child: InkWell(
                          onTap: () => setState(() => selected = date),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppTheme.primaryContainer
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: !active && sameDay(date, today)
                                  ? Border.all(
                                      color: AppTheme.primary.withValues(
                                        alpha: .35,
                                      ),
                                    )
                                  : null,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('E', 'en_US').format(date),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: active
                                        ? AppTheme.onPrimaryContainer
                                        : AppTheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  date.day.toString(),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? AppTheme.onPrimaryContainer
                                        : AppTheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 6,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (pending)
                                        _dot(
                                          active
                                              ? AppTheme.onPrimaryContainer
                                                    .withValues(alpha: .7)
                                              : AppTheme.primary,
                                        ),
                                      if (pending && completed)
                                        const SizedBox(width: 4),
                                      if (completed) _dot(AppTheme.secondary),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tasks for ${DateFormat('MMM d', 'en_US').format(selected)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppTheme.outlineVariant.withValues(alpha: .4),
                      ),
                    ),
                    child: Text(
                      dayTasks.length.toString() +
                          (dayTasks.length == 1 ? ' task' : ' tasks'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: dayTasks.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_available_outlined,
                              color: AppTheme.outline,
                              size: 32,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No tasks for this day',
                              style: TextStyle(
                                color: AppTheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: dayTasks.length,
                        itemBuilder: (_, index) {
                          final task = dayTasks[index];
                          return DismissibleTaskCard(
                            key: ValueKey(task.id),
                            task: task,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
  Widget _dot(Color color) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
