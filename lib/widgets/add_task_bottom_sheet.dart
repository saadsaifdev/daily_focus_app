import 'package:daily_focus_app/cubits/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/widgets/add_task_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';

class AddTaskBottomSheet extends StatelessWidget {
  const AddTaskBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: BlocProvider(
          create: (context) => AddTaskCubit(),
          child: BlocConsumer<AddTaskCubit, AddTaskState>(
            listener: (context, state) {
              if (state is AddTaskFailure) {
                debugPrint('Failed to add task: ${state.errMessage}');
              }
              if (state is AddTaskSuccess &&
                  ModalRoute.of(context)?.isCurrent == true) {
                Navigator.pop(context, state.task);
              }
            },
            builder: (context, state) {
              return ModalProgressHUD(
                inAsyncCall: state is AddTaskLoading,
                child: const SingleChildScrollView(child: AddTaskForm()),
              );
            },
          ),
        ),
      ),
    );
  }
}