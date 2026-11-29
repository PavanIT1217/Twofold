import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../backup/drive_backup.dart';
import '../../core/crypto/errors.dart';
import '../../core/crypto/password_generator.dart';
import '../../sync/secure_channel.dart';
import '../app_scope.dart';
import '../theme.dart';
import 'ios_primitives.dart';

/// A password field with a clean show/hide toggle and tactile feedback.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Master password',
    this.autofocus = false,
    this.onSubmitted,
    this.validator,
    this.helper,
    this.autofillHints = const [AutofillHints.password],
    this.textInputAction,
  });

  final TextEditingController controller;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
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
    autofillHints: widget.autofillHints,
    textInputAction: widget.textInputAction,
    onFieldSubmitted: widget.onSubmitted,
    validator: widget.validator,
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      helperMaxLines: 3,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        icon: Icon(
          _hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
          size: 20,
        ),
        onPressed: () {
          HapticFeedback.selectionClick();
          setState(() => _hidden = !_hidden);
        },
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
    HapticFeedback.mediumImpact();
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
  Widget build(BuildContext context) {
    final tf = context.tf;
    final onPressed = widget.onPressed == null || _busy ? null : _run;
    if (_busy) {
      return FilledButton(
        onPressed: null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoActivityIndicator(color: tf.inkSecondary, radius: 9),
            const SizedBox(width: 10),
            Text(widget.label),
          ],
        ),
      );
    }
    if (widget.icon == null) {
      return FilledButton(onPressed: onPressed, child: Text(widget.label));
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(widget.icon, size: 19),
      label: Text(widget.label),
    );
  }
}

/// An iOS section header above a grouped list.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text.toUpperCase(),
              style: context.type.footnoteSecondary.copyWith(
                letterSpacing: 0.1,
              ),
            ),
          ),
        ),
        ?trailing,
      ],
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

/// Shows an error in a floating pill toast with haptic feedback.
void showError(BuildContext context, Object error) {
  HapticFeedback.heavyImpact();
  final msg = formatError(error);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: context.tf.danger,
        duration: const Duration(seconds: 4),
      ),
    );
}

void showMessage(BuildContext context, String message) {
  HapticFeedback.lightImpact();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 2600),
      ),
    );
}

/// Asks before doing something. An iOS alert on Apple platforms, a
/// Material dialog elsewhere.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async {
  if (destructive) HapticFeedback.mediumImpact();
  if (isApple(context)) {
    return await showCupertinoDialog<bool>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: Text(title),
            content: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(message),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              CupertinoDialogAction(
                isDestructiveAction: destructive,
                isDefaultAction: !destructive,
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }
  final tf = context.tf;
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 44),
                backgroundColor: destructive ? tf.danger : tf.accent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

/// Asks for one line of text, e.g. a new vault name.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? message,
  String initial = '',
  String placeholder = '',
  String action = 'Save',
}) => showAdaptiveDialog<String>(
  context: context,
  builder: (_) => _PromptDialog(
    title: title,
    message: message,
    initial: initial,
    placeholder: placeholder,
    action: action,
  ),
);

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.message,
    required this.initial,
    required this.placeholder,
    required this.action,
  });

  final String title;
  final String? message;
  final String initial;
  final String placeholder;
  final String action;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    if (isApple(context)) {
      return CupertinoAlertDialog(
        title: Text(widget.title),
        content: Column(
          children: [
            if (widget.message != null) ...[
              const SizedBox(height: 4),
              Text(widget.message!),
            ],
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _controller,
              autofocus: true,
              placeholder: widget.placeholder,
              textCapitalization: TextCapitalization.sentences,
              clearButtonMode: OverlayVisibilityMode.editing,
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: _submit,
            child: Text(widget.action),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) Text(widget.message!),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(hintText: widget.placeholder),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}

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

/// Four-segment animated strength indicator for a new master password.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final text = value.text;
        if (text.isEmpty) return const SizedBox.shrink();
        final strength = evaluatePasswordStrength(text);
        final activeSegments = switch (strength) {
          PasswordStrength.weak => 1,
          PasswordStrength.fair => 2,
          PasswordStrength.good => 3,
          PasswordStrength.strong => 4,
        };
        final color = switch (strength) {
          PasswordStrength.weak => tf.danger,
          PasswordStrength.fair => tf.warning,
          PasswordStrength.good => tf.gold,
          PasswordStrength.strong => tf.ok,
        };
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: 5,
                          decoration: BoxDecoration(
                            color: i < activeSegments
                                ? color
                                : tf.surfaceSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      if (i < 3) const SizedBox(width: 5),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                strength.label,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens an external URL (website, phone dialer) without triggering auto-lock.
Future<void> openExternalUri(BuildContext context, Uri uri) async {
  HapticFeedback.lightImpact();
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
