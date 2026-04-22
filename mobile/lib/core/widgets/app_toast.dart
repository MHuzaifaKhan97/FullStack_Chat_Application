import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Global toast utility — call from anywhere (controllers, pages, etc.)
/// without a BuildContext.
///
///   AppToast.showError('Invalid credentials');
///   AppToast.showSuccess('Profile updated!');
///   AppToast.showInfo('Connecting…');
abstract class AppToast {
  AppToast._();

  static void showError(String message) =>
      _show(message: message, icon: Icons.error_rounded, color: AppTheme.error);

  static void showSuccess(String message) => _show(
    message: message,
    icon: Icons.check_circle_rounded,
    color: AppTheme.accent,
  );

  static void showInfo(String message) => _show(
    message: message,
    icon: Icons.info_rounded,
    color: AppTheme.primary,
  );

  static void _show({
    required String message,
    required IconData icon,
    required Color color,
  }) {
    Get.closeCurrentSnackbar();
    Get.snackbar(
      '',
      '',
      titleText: const SizedBox.shrink(),
      messageText: _ToastContent(icon: icon, color: color, message: message),
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.transparent,
      boxShadows: const [],
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      duration: const Duration(seconds: 4),
      animationDuration: const Duration(milliseconds: 350),
      isDismissible: true,
    );
  }
}

class _ToastContent extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _ToastContent({
    required this.icon,
    required this.color,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
