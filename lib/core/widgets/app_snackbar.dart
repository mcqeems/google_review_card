import 'package:material_ui/material_ui.dart';

enum AppSnackbarTone { success, error, info }

/// Unified floating Material 3 snackbar/toast feedback for every user action.
final class AppSnackbar {
  const AppSnackbar._();

  static void success(BuildContext context, String message) =>
      show(context, message: message, tone: AppSnackbarTone.success);

  static void error(BuildContext context, String message) =>
      show(context, message: message, tone: AppSnackbarTone.error);

  static void info(BuildContext context, String message) =>
      show(context, message: message, tone: AppSnackbarTone.info);

  static void show(
    BuildContext context, {
    required String message,
    required AppSnackbarTone tone,
    Duration? duration,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final (Color background, Color foreground, IconData icon) = switch (tone) {
      AppSnackbarTone.success => (
          isDark ? const Color(0xFF1B3B2B) : const Color(0xFFE6F4EA),
          isDark ? const Color(0xFF81C995) : const Color(0xFF137333),
          Icons.check_circle_outline_rounded,
        ),
      AppSnackbarTone.error => (
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.error_outline_rounded,
        ),
      AppSnackbarTone.info => (
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
          Icons.info_outline_rounded,
        ),
    };

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: duration ??
              (tone == AppSnackbarTone.error
                  ? const Duration(seconds: 4)
                  : const Duration(seconds: 3)),
          backgroundColor: background,
          showCloseIcon: true,
          closeIconColor: foreground,
          content: Row(
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
