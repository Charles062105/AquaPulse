import 'package:material_ui/material_ui.dart';

Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        destructive ? Icons.warning_amber_rounded : Icons.help_outline,
        color: destructive
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
      ),
      title: Text(title),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
      actionsAlignment: MainAxisAlignment.end,
    ),
  );
  return confirmed ?? false;
}

Future<void> showAppFeedback(
  BuildContext context, {
  required String title,
  required String message,
  bool isError = false,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final color = isError ? colorScheme.error : colorScheme.primary;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        isError ? Icons.error_outline : Icons.check_circle_outline,
        color: color,
        size: 36,
      ),
      title: Text(title),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
      actionsAlignment: MainAxisAlignment.center,
    ),
  );
}
