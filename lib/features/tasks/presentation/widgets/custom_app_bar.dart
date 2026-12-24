import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_search_icon.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    required this.searchIcon,
    required this.onSearchTap,
    required this.onCalendarTap,
  });
  final String title;
  final IconData searchIcon;
  final VoidCallback onSearchTap;
  final VoidCallback onCalendarTap;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: kPrimaryColor,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        Spacer(),
        CustomSearchIcon(
          icon: Icons.calendar_month_rounded,
          onTap: onCalendarTap,
        ),
        const SizedBox(width: 8),
        CustomSearchIcon(icon: searchIcon, onTap: onSearchTap),
      ],
    );
  }
}
