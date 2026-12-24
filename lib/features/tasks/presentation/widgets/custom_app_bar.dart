import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/core/theme/app_theme.dart';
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
      IconButton(
        tooltip: 'Calendar',
        onPressed: onCalendarTap,
        icon: const Icon(Icons.calendar_month_rounded, color: kPrimaryColor),
      ),
      IconButton(
        tooltip: 'Search',
        onPressed: onSearchTap,
        icon: Icon(searchIcon, color: kPrimaryColor),
      ),
      PopupMenuButton<String>(
        tooltip: 'More options',
        icon: const Icon(Icons.more_vert, color: kPrimaryColor),
        color: AppTheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: AppTheme.outlineVariant.withValues(alpha: .4),
          ),
        ),
        onSelected: (value) {
          if (value == 'trash') {
            onTrashTap();
          } else {
            onSettingsTap();
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'trash',
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.onSurface,
                ),
                const SizedBox(width: 12),
                Text(trashedCount > 0 ? 'Trash ($trashedCount)' : 'Trash'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'settings',
            child: Row(
              children: [
                Icon(Icons.settings_outlined, color: AppTheme.onSurface),
                SizedBox(width: 12),
                Text('Settings'),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
