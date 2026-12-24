import 'package:daily_focus_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

void showTaskSnackBar(
  ScaffoldMessengerState messenger,
  String message, {
  VoidCallback? onUndo,
}) {
  if (!messenger.mounted) return;
  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 4),
      persist: false,
      dismissDirection: DismissDirection.down,
      content: Row(
        children: [
          const Icon(
            Icons.delete_outline,
            size: 20,
            color: AppTheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.onSurface, fontSize: 14),
            ),
          ),
        ],
      ),
      action: onUndo == null
          ? null
          : SnackBarAction(
              label: 'Undo',
              textColor: AppTheme.primary,
              onPressed: onUndo,
            ),
    ),
  );
}
