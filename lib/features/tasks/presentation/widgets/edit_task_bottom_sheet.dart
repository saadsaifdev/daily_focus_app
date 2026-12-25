import 'package:daily_focus_app/features/tasks/presentation/widgets/task_sheet_handle.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_extra_fields.dart';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/category_cards.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_text_field.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/primary_button.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/priority_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/due_date_selector.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EditTaskBottomSheet extends StatefulWidget {
  final TaskModel taskToEdit;

  const EditTaskBottomSheet({super.key, required this.taskToEdit});

  @override
  State<EditTaskBottomSheet> createState() => _EditTaskBottomSheetState();
}

class _EditTaskBottomSheetState extends State<EditTaskBottomSheet> {
  late TextEditingController titleController;
  late TextEditingController subtitleController;
  late String selectedPriority;
  late String selectedCategory;
  bool isSaving = false;
  DateTime? dueDate;
  bool reminderEnabled = false;
  TaskRepeatRule repeat = TaskRepeatRule.none;
  List<SubtaskItem> subtasks = [];

  Future<void> _saveTask() async {
    if (isSaving) return;
    final title = titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a task title')),
      );
      return;
    }

    final task = widget.taskToEdit;
    final oldTitle = task.title;
    final oldSubtitle = task.subtitle;
    final oldPriority = task.priority;
    final oldCategory = task.category;
    final oldDueDate = task.dueDate;
    final oldTime = task.time;
    final oldReminder = task.reminderEnabled;
    final oldRepeat = task.repeatRule;
    final oldSubtasks = task.encodedSubtasks;
    final tasksCubit = context.read<TasksCubit>();
    setState(() => isSaving = true);
    task
      ..title = title
      ..subtitle = subtitleController.text.trim()
      ..priority = selectedPriority
      ..category = selectedCategory
      ..dueDate = dueDate
      ..reminderEnabled = reminderEnabled
      ..repeatRule = repeat.storedValue
      ..encodedSubtasks = SubtaskItem.encode(subtasks);
    if (dueDate != null) {
      task.time = DateFormat('h:mm a', 'en_US').format(dueDate!);
    }
    try {
      await tasksCubit.saveTask(task);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (_) {
      task
        ..title = oldTitle
        ..subtitle = oldSubtitle
        ..priority = oldPriority
        ..category = oldCategory
        ..dueDate = oldDueDate
        ..reminderEnabled = oldReminder
        ..time = oldTime
        ..repeatRule = oldRepeat
        ..encodedSubtasks = oldSubtasks;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not update task')));
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.taskToEdit.title);
    subtitleController = TextEditingController(
      text: widget.taskToEdit.subtitle,
    );
    selectedPriority = widget.taskToEdit.priority;
    selectedCategory = widget.taskToEdit.category;
    dueDate = widget.taskToEdit.dueDate;
    reminderEnabled = dueDate != null && widget.taskToEdit.isReminderEnabled;
    repeat = dueDate == null ? TaskRepeatRule.none : widget.taskToEdit.repeat;
    subtasks = widget.taskToEdit.subtasks;
  }

  @override
  void dispose() {
    titleController.dispose();
    subtitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TaskSheetHandle(),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: kPrimaryContainer,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Edit Focus Task",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close,
                              color: kOnSurfaceVariant,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),

                    CustomTextField(
                      controller: titleController,
                      hintText: "Task Title",
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: subtitleController,
                      hintText: "Task Subtitle / Details",
                      maxLines: 3,
                    ),
                    const SizedBox(height: 25),

                    Row(
                      children: [
                        const Text(
                          "PRIORITY",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "Required",
                          style: TextStyle(
                            color: kPrimaryContainer,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        PriorityCard(
                          label: "HIGH",
                          dotColor: const Color(0xFFFFB4AB),
                          selectedColor: const Color(0xFF93000A),
                          isSelected: selectedPriority == 'HIGH',
                          onTap: () {
                            setState(() {
                              selectedPriority = 'HIGH';
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        PriorityCard(
                          label: "MEDIUM",
                          dotColor: const Color(0xFF4EDEA3),
                          selectedColor: const Color(0xFF00A572),
                          isSelected: selectedPriority == 'MEDIUM',
                          onTap: () {
                            setState(() {
                              selectedPriority = 'MEDIUM';
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        PriorityCard(
                          label: "LOW",
                          dotColor: Colors.grey,
                          selectedColor: Colors.white.withValues(alpha: 0.15),
                          isSelected: selectedPriority == 'LOW',
                          onTap: () {
                            setState(() {
                              selectedPriority = 'LOW';
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Text(
                          "CATEGORY",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "Single choice",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          CategoryCard(
                            onTap: () =>
                                setState(() => selectedCategory = 'WORK'),
                            label: "Work",
                            icon: Icons.computer,
                            isSelected: selectedCategory == 'WORK',
                          ),
                          const SizedBox(width: 8),
                          CategoryCard(
                            onTap: () =>
                                setState(() => selectedCategory = 'PERSONAL'),
                            label: "Personal",
                            icon: Icons.person_outline,
                            isSelected: selectedCategory == 'PERSONAL',
                          ),
                          const SizedBox(width: 8),
                          CategoryCard(
                            onTap: () =>
                                setState(() => selectedCategory = 'DESIGN'),
                            label: "Design",
                            icon: Icons.palette_outlined,
                            isSelected: selectedCategory == 'DESIGN',
                          ),
                          const SizedBox(width: 8),
                          CategoryCard(
                            onTap: () =>
                                setState(() => selectedCategory = 'HEALTH'),
                            label: "Health",
                            icon: Icons.favorite_border,
                            isSelected: selectedCategory == 'HEALTH',
                          ),
                          const SizedBox(width: 8),
                          CategoryCard(
                            onTap: () =>
                                setState(() => selectedCategory = 'READING'),
                            label: "Reading",
                            icon: Icons.menu_book_outlined,
                            isSelected: selectedCategory == 'READING',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    DueDateSelector(
                      value: dueDate,
                      onChanged: (value) => setState(() {
                        dueDate = value;
                        if (value == null) {
                          repeat = TaskRepeatRule.none;
                          reminderEnabled = false;
                        }
                      }),
                    ),
                    TaskExtraFields(
                      dueDate: dueDate,
                      reminderEnabled: reminderEnabled,
                      onReminderChanged: (value) =>
                          setState(() => reminderEnabled = value),
                      requestReminderPermission: context
                          .read<TasksCubit>()
                          .notifications
                          .requestPermissions,
                      repeat: repeat,
                      subtasks: subtasks,
                      onRepeatChanged: (value) =>
                          setState(() => repeat = value),
                      onSubtasksChanged: (value) =>
                          setState(() => subtasks = value),
                    ),
                    const SizedBox(height: 30),

                    PrimaryButton(
                      isLoading: isSaving,
                      title: "Update Task",
                      icon: Icons.check,
                      onTap: _saveTask,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
