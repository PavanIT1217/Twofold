import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../backup/drive_backup.dart';
import '../../core/crypto/errors.dart';
import '../../core/crypto/password_generator.dart';
import '../../sync/secure_channel.dart';
import '../app_scope.dart';

/// A password field with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Master password',
    this.autofocus = false,
    this.onSubmitted,
    this.validator,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final String? helper;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    autofocus: widget.autofocus,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: TextInputType.visiblePassword,
    onFieldSubmitted: widget.onSubmitted,
    validator: widget.validator,
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      helperMaxLines: 3,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Show' : 'Hide',
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    ),
  );
}

/// Checks a new master password: long enough to resist guessing.
String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.length < 10) {
    return 'Use at least 10 characters. A short sentence works well.';
  }
  if (RegExp(r'^(.)\1*$').hasMatch(v)) {
    return 'Pick something less predictable.';
  }
  return null;
}

/// A button that shows a spinner while [onPressed] runs.
class BusyButton extends StatefulWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    // Let the spinner paint before slow work (key derivation) starts.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: widget.onPressed == null || _busy ? null : _run,
    icon: _busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(widget.icon ?? Icons.arrow_forward),
    label: Text(widget.label),
  );
}

/// A small heading above a group of settings or fields.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.secondary,
      ),
    ),
  );
}

/// Converts a thrown error into a user-readable message.
String formatError(Object error) => switch (error) {
  TwofoldCryptoException(:final message) => message,
  DriveBackupException(:final message) => message,
  ChannelException(:final message) => message,
  StateError(:final message) => message,
  _ => '$error',
};

/// Shows an error in a snack bar with a readable message.
void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(formatError(error))));
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Formats a date as e.g. "15 Mar 2027".
String formatDate(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

String timeAgo(DateTime t, [DateTime? now]) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  if (d.inDays < 30) return '${d.inDays} days ago';
  return formatDate(t);
}

/// Live strength indicator for a new master password.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final text = value.text;
          if (text.isEmpty) return const SizedBox.shrink();
          final strength = evaluatePasswordStrength(text);
          final color = switch (strength) {
            PasswordStrength.weak => Theme.of(context).colorScheme.error,
            PasswordStrength.fair => Colors.orange.shade700,
            PasswordStrength.good => Colors.teal.shade600,
            PasswordStrength.strong => Colors.green.shade700,
          };
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: strength.progress,
                      minHeight: 6,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  strength.label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          );
        },
      );
}

/// Opens an external URL (website, phone dialer) without triggering auto-lock.
Future<void> openExternalUri(BuildContext context, Uri uri) async {
  final app = AppScope.read(context);
  final launched = await app.whileAway(
    () => launchUrl(uri, mode: LaunchMode.externalApplication),
  );
  if (!launched && context.mounted) {
    showMessage(context, 'Could not open $uri');
  }
}

/// Anchor rectangle for iPadOS share sheets, which crash if no non-zero
/// `sharePositionOrigin` is provided.
Rect shareOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box != null && box.hasSize && !box.size.isEmpty) {
    return box.localToGlobal(Offset.zero) & box.size;
  }
  final size = MediaQuery.sizeOf(context);
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 1,
    height: 1,
  );
}
