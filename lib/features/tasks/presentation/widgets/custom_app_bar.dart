import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_search_icon.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    required this.searchIcon,
    required this.onSearchTap,
    required this.onCalendarTap,
    required this.onTrashTap,
    required this.onSettingsTap,
    required this.trashedCount,
  });
  final String title;
  final IconData searchIcon;
  final VoidCallback onSearchTap, onCalendarTap, onTrashTap, onSettingsTap;
  final int trashedCount;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: kPrimaryColor,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Tooltip(
        message: 'Settings',
        child: CustomSearchIcon(
          icon: Icons.settings_outlined,
          onTap: onSettingsTap,
        ),
      ),
      const SizedBox(width: 4),
      Stack(
        clipBehavior: Clip.none,
        children: [
          Tooltip(
            message: 'Trash',
            child: CustomSearchIcon(
              icon: Icons.delete_outline_rounded,
              onTap: onTrashTap,
            ),
          ),
          if (trashedCount > 0)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(width: 4),
      CustomSearchIcon(
        icon: Icons.calendar_month_rounded,
        onTap: onCalendarTap,
      ),
      const SizedBox(width: 4),
      CustomSearchIcon(icon: searchIcon, onTap: onSearchTap),
    ],
  );
}
