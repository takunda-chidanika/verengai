import 'package:flutter/material.dart';

/// A yes/no dialog, with the destructive option coloured as such.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: destructive ? TextButton.styleFrom(foregroundColor: scheme.error) : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// A single-field text prompt, used for renaming and for creating folders.
///
/// Returns the trimmed text, or null if the user cancelled or left it empty.
Future<String?> promptForText(
  BuildContext context, {
  required String title,
  String? initialValue,
  String label = 'Name',
  String confirmLabel = 'Save',
  TextInputType? keyboardType,
  bool obscureText = false,
}) async {
  final result = await showDialog<String>(
    context: context,
    barrierDismissible: !obscureText,
    builder: (context) => _PromptDialog(
      title: title,
      initialValue: initialValue,
      label: label,
      confirmLabel: confirmLabel,
      keyboardType: keyboardType,
      obscureText: obscureText,
    ),
  );
  final trimmed = result?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// The prompt's body.
///
/// This is a widget rather than a controller built inside [promptForText] because of when Flutter
/// tears things down. `showDialog` completes as soon as the route *starts* popping, while the exit
/// animation is still running and the field is still painting - so disposing the controller at that
/// point kills it a frame before its last use, which surfaces as "A TextEditingController was used
/// after being disposed". A widget that owns its controller is disposed by the framework once the
/// route is genuinely gone.
class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.initialValue,
    required this.label,
    required this.confirmLabel,
    required this.keyboardType,
    required this.obscureText,
  });

  final String title;
  final String? initialValue;
  final String label;
  final String confirmLabel;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: widget.keyboardType,
        obscureText: widget.obscureText,
        textCapitalization: widget.obscureText
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
