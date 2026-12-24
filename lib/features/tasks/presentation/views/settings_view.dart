import 'package:daily_focus_app/core/services/settings_service.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/views/trash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsHolder>().settings;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceLow,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => _section('Calendar', [
              const Text('Week starts on'),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {
                    DateTime.saturday: 'Sat',
                    DateTime.sunday: 'Sun',
                    DateTime.monday: 'Mon',
                  }.entries)
                    ChoiceChip(
                      selectedColor: AppTheme.primaryContainer,
                      backgroundColor: AppTheme.surfaceHigh,
                      checkmarkColor: AppTheme.onPrimaryContainer,
                      labelStyle: TextStyle(
                        color: settings.weekStartDay == entry.key
                            ? AppTheme.onPrimaryContainer
                            : AppTheme.onSurfaceVariant,
                      ),
                      label: Text(entry.value),
                      selected: settings.weekStartDay == entry.key,
                      onSelected: (_) => settings.setWeekStartDay(entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Default view'),
              Wrap(
                spacing: 8,
                children: [
                  for (final month in [false, true])
                    ChoiceChip(
                      selectedColor: AppTheme.primaryContainer,
                      backgroundColor: AppTheme.surfaceHigh,
                      checkmarkColor: AppTheme.onPrimaryContainer,
                      labelStyle: TextStyle(
                        color: settings.calendarMonthView == month
                            ? AppTheme.onPrimaryContainer
                            : AppTheme.onSurfaceVariant,
                      ),
                      label: Text(month ? 'Month' : 'Week'),
                      selected: settings.calendarMonthView == month,
                      onSelected: (_) => settings.setCalendarMonthView(month),
                    ),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => _section('Notifications', [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Task Reminders'),
                value: settings.notificationsEnabled,
                onChanged: (value) async {
                  final cubit = context.read<TasksCubit>();
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (!value) {
                      await settings.setNotificationsEnabled(false);
                      await cubit.notifications.cancelAll();
                    } else {
                      final granted = await cubit.notifications
                          .requestPermissions();
                      if (!context.mounted) return;
                      if (!granted) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Notification permission denied'),
                          ),
                        );
                        return;
                      }
                      await settings.setNotificationsEnabled(true);
                      await cubit.reconcileReminders();
                    }
                  } catch (_) {
                    if (context.mounted) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Could not update notifications'),
                        ),
                      );
                    }
                  }
                },
              ),
            ]),
          ),
          const SizedBox(height: 16),
          _section('Data & About', [
            BlocBuilder<TasksCubit, TasksState>(
              builder: (context, state) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Trash'),
                trailing: Text(
                  context.read<TasksCubit>().trashedCount.toString(),
                ),
                onTap: () {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const TrashView()),
                  );
                },
              ),
            ),
            const Text(
              'Daily Focus stores your tasks locally on this device.',
              style: TextStyle(color: AppTheme.onSurfaceVariant),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}
