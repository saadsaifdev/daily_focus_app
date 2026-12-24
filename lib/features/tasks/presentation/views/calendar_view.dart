import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/add_task_bottom_sheet.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/dismissible_task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key, this.initialDate});
  final DateTime? initialDate;
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late DateTime selected;
  @override
  void initState() {
    super.initState();
    selected = DateUtils.dateOnly(widget.initialDate ?? DateTime.now());
  }

  DateTime shift(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);
  bool same(DateTime? a, DateTime b) => a != null && DateUtils.isSameDay(a, b);
  DateTime monthShift(DateTime d, int n) {
    final first = DateTime(d.year, d.month + n);
    return DateTime(
      first.year,
      first.month,
      d.day.clamp(1, DateUtils.getDaysInMonth(first.year, first.month)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsHolder>().settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final month = settings.calendarMonthView;
        final today = DateUtils.dateOnly(DateTime.now());
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppTheme.surfaceLow,
            title: const Text('Calendar'),
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: kPrimaryContainer,
            foregroundColor: kCardBackgroundColor,
            shape: const CircleBorder(),
            onPressed: () {
              final now = DateTime.now();
              final nextHour = DateTime(
                now.year,
                now.month,
                now.day,
                now.hour + 1,
              );
              final due = same(selected, now)
                  ? (same(nextHour, now)
                        ? nextHour
                        : DateTime(
                            now.year,
                            now.month,
                            now.day,
                            23,
                            59,
                            59,
                            999,
                          ))
                  : DateTime(selected.year, selected.month, selected.day, 9);
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: kCardBackgroundColor,
                builder: (_) => AddTaskBottomSheet(initialDueDate: due),
              );
            },
            child: const Icon(Icons.add, size: 28),
          ),
          body: BlocBuilder<TasksCubit, TasksState>(
            builder: (context, state) {
              final tasks = (context.read<TasksCubit>().tasks ?? <TaskModel>[])
                  .where((t) => t.deletedAt == null)
                  .toList();
              final dayTasks = tasks
                  .where((t) => same(t.dueDate, selected))
                  .toList();
              final first = month
                  ? DateTime(selected.year, selected.month)
                  : selected;
              final offset = (first.weekday - settings.weekStartDay + 7) % 7;
              final start = shift(first, -offset);
              final count = month
                  ? ((offset +
                                DateUtils.getDaysInMonth(
                                  first.year,
                                  first.month,
                                ) +
                                6) ~/
                            7) *
                        7
                  : 7;
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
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
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: month ? 'Previous month' : 'Previous week',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(
                            () => selected = month
                                ? monthShift(selected, -1)
                                : shift(selected, -7),
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        IconButton(
                          tooltip: month ? 'Next month' : 'Next week',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(
                            () => selected = month
                                ? monthShift(selected, 1)
                                : shift(selected, 7),
                          ),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                        OutlinedButton(
                          onPressed: () => setState(() => selected = today),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Today'),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final value in [false, true])
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              selectedColor: AppTheme.primaryContainer,
                              backgroundColor: AppTheme.surfaceHigh,
                              checkmarkColor: AppTheme.onPrimaryContainer,
                              labelStyle: TextStyle(
                                color: month == value
                                    ? AppTheme.onPrimaryContainer
                                    : AppTheme.onSurfaceVariant,
                              ),
                              label: Text(value ? 'Month' : 'Week'),
                              selected: month == value,
                              onSelected: (_) =>
                                  settings.setCalendarMonthView(value),
                            ),
                          ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: List.generate(
                              7,
                              (i) => Expanded(
                                child: Center(
                                  child: Text(
                                    DateFormat(
                                      'E',
                                      'en_US',
                                    ).format(shift(start, i)),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          for (var row = 0; row < count ~/ 7; row++)
                            Row(
                              children: List.generate(7, (i) {
                                final date = shift(start, row * 7 + i);
                                final active = same(date, selected);
                                final matching = tasks.where(
                                  (t) => same(t.dueDate, date),
                                );
                                final pending = matching.any(
                                  (t) => !t.isCompleted,
                                );
                                final completed = matching.any(
                                  (t) => t.isCompleted,
                                );
                                return Expanded(
                                  child: InkWell(
                                    key: ValueKey(date),
                                    onTap: () =>
                                        setState(() => selected = date),
                                    child: Container(
                                      height: month ? 45 : 64,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? AppTheme.primaryContainer
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                        border: !active && same(date, today)
                                            ? Border.all(
                                                color: AppTheme.primary
                                                    .withValues(alpha: .5),
                                              )
                                            : null,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            date.day.toString(),
                                            style: TextStyle(
                                              color: active
                                                  ? AppTheme.onPrimaryContainer
                                                  : month &&
                                                        date.month !=
                                                            selected.month
                                                  ? AppTheme.outline
                                                  : AppTheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          SizedBox(
                                            height: 6,
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                if (pending)
                                                  dot(
                                                    active && !month
                                                        ? AppTheme
                                                              .onPrimaryContainer
                                                              .withValues(
                                                                alpha: .7,
                                                              )
                                                        : AppTheme.primary,
                                                  ),
                                                if (pending && completed)
                                                  const SizedBox(width: 4),
                                                if (completed)
                                                  dot(AppTheme.secondary),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tasks for ${DateFormat('MMM d', 'en_US').format(selected)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          dayTasks.length.toString() +
                              (dayTasks.length == 1 ? ' task' : ' tasks'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: dayTasks.isEmpty
                          ? const Center(
                              child: Text(
                                'No tasks for this day',
                                style: TextStyle(
                                  color: AppTheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: dayTasks.length,
                              itemBuilder: (_, i) => DismissibleTaskCard(
                                key: ValueKey(dayTasks[i].id),
                                task: dayTasks[i],
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget dot(Color color) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
