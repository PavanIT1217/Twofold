import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_controller.dart';
import '../../data/models.dart';
import '../app_scope.dart';
import '../onboarding/recovery_kit_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'trash_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  static const _lockChoices = {
    0: 'Immediately',
    30: 'After 30 seconds',
    60: 'After 1 minute',
    300: 'After 5 minutes',
    900: 'After 15 minutes',
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final vault = app.vault;
    if (vault == null) return const SizedBox.shrink();
    final s = app.settings;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Settings', style: displaySerif(context, size: 30)),
                      const SizedBox(height: 3),
                      Text(
                        '${app.myName} · ${vault.roster.vaultName}',
                        style: TextStyle(color: tf.inkSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 116),
                sliver: SliverList.list(
                  children: [
                    // Vault Protection Summary Card
                    _VaultHealthCard(
                      biometricsOn: s.biometrics,
                      backupOn: s.driveBackup,
                      autoLockLabel:
                          _lockChoices[s.autoLockSeconds] ??
                          '${s.autoLockSeconds}s',
                    ),
                    const SectionHeader('Security'),
                    InsetGroup(
                      dividerIndent: 60,
                      children: [
                        _SettingsRow(
                          icon: CupertinoIcons.timer,
                          iconBg: tf.accentSoft,
                          iconFg: tf.accent,
                          title: 'Lock when I leave the app',
                          subtitle:
                              _lockChoices[s.autoLockSeconds] ??
                              '${s.autoLockSeconds} seconds',
                          onTap: () => _pickAutoLock(context),
                        ),
                        FutureBuilder<bool>(
                          future: app.biometricsAvailable(),
                          builder: (context, snap) => SwitchListTile.adaptive(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            secondary: IconBadge(
                              icon: CupertinoIcons.viewfinder,
                              backgroundColor: tf.okSoft,
                              iconColor: tf.ok,
                              size: 32,
                              iconSize: 16,
                            ),
                            title: const Text(
                              'Unlock with fingerprint or face',
                            ),
                            subtitle: Text(
                              snap.data == false
                                  ? 'Not set up on this phone'
                                  : 'Your master password still works too',
                            ),
                            value: s.biometrics,
                            onChanged: snap.data == true
                                ? (on) async {
                                    HapticFeedback.selectionClick();
                                    try {
                                      await app.setBiometrics(on);
                                    } on Object catch (e) {
                                      if (context.mounted) {
                                        showError(context, e);
                                      }
                                    }
                                  }
                                : null,
                          ),
                        ),
                        _SettingsRow(
                          icon: Icons.password_rounded,
                          iconBg: tf.goldSoft,
                          iconFg: tf.gold,
                          title: 'Change master password',
                          onTap: () => _changePassword(context),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.doc_text_fill,
                          iconBg: tf.goldSoft,
                          iconFg: tf.gold,
                          title: 'Make a new recovery kit',
                          subtitle: 'Your old printed kit stops working',
                          onTap: () => _newRecoveryKit(context),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.checkmark_shield_fill,
                          iconBg: tf.okSoft,
                          iconFg: tf.ok,
                          title: 'Test my recovery key',
                          subtitle: 'Check that your printed kit still works',
                          onTap: () => _testRecoveryKey(context),
                        ),
                      ],
                    ),
                    const SectionHeader('Backup'),
                    InsetGroup(
                      dividerIndent: 60,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          secondary: IconBadge(
                            icon: CupertinoIcons.cloud_fill,
                            backgroundColor: tf.accentSoft,
                            iconColor: tf.accent,
                            size: 32,
                            iconSize: 16,
                          ),
                          title: const Text('Back up to my Google Drive'),
                          subtitle: Text(
                            s.driveBackup
                                ? (s.lastBackupAt == null
                                      ? 'Not backed up yet'
                                      : 'Last backup ${timeAgo(s.lastBackupAt!)}')
                                : 'Encrypted, in a private app folder only Twofold can see',
                          ),
                          value: s.driveBackup,
                          onChanged: (on) async {
                            HapticFeedback.selectionClick();
                            try {
                              await app.setDriveBackup(on);
                            } on Object catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                        ),
                        if (s.driveBackup)
                          _SettingsRow(
                            icon: CupertinoIcons.cloud_upload,
                            iconBg: tf.okSoft,
                            iconFg: tf.ok,
                            busy: app.backingUp,
                            title: 'Back up now',
                            subtitle: app.lastBackupError,
                            subtitleIsError: app.lastBackupError != null,
                            onTap: app.backingUp ? null : () => app.backupNow(),
                          ),
                        _SettingsRow(
                          icon: CupertinoIcons.folder_fill,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'Save a backup file',
                          subtitle: 'Encrypted. Save to iCloud Drive, Files, or a USB drive.',
                          onTap: () => _exportBackup(context),
                        ),
                      ],
                    ),
                    const SectionHeader('Vault'),
                    InsetGroup(
                      dividerIndent: 60,
                      children: [
                        if (vault.myRole == Role.owner)
                          _SettingsRow(
                            icon: CupertinoIcons.pencil,
                            iconBg: tf.accentSoft,
                            iconFg: tf.accent,
                            title: 'Rename vault',
                            subtitle: vault.roster.vaultName,
                            onTap: () => _rename(context),
                          ),
                        _SettingsRow(
                          icon: CupertinoIcons.trash,
                          iconBg: tf.dangerSoft,
                          iconFg: tf.danger,
                          title: 'Trash',
                          subtitle:
                              '${vault.trash.length} ${vault.trash.length == 1 ? 'item' : 'items'} · emptied after 30 days',
                          onTap: () => Navigator.push(
                            context,
                            appRoute<void>(const TrashScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SectionHeader('About'),
                    InsetGroup(
                      dividerIndent: 60,
                      children: [
                        _SettingsRow(
                          icon: CupertinoIcons.globe,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'twofold.webappslab.com',
                          subtitle: 'How Twofold works and security model',
                          external: true,
                          onTap: () => openExternalUri(
                            context,
                            Uri.parse('https://twofold.webappslab.com'),
                          ),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.hand_raised_fill,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'Privacy policy',
                          external: true,
                          onTap: () => openExternalUri(
                            context,
                            Uri.parse(
                              'https://twofold.webappslab.com/privacy.html',
                            ),
                          ),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.question_circle_fill,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'Support & FAQ',
                          external: true,
                          onTap: () => openExternalUri(
                            context,
                            Uri.parse(
                              'https://twofold.webappslab.com/support.html',
                            ),
                          ),
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.doc_on_clipboard,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'Copy diagnostics',
                          subtitle: 'Sanitized status for support — no vault data or keys',
                          onTap: () async {
                            await app.clipboard.copy(app.diagnosticReport());
                            if (context.mounted) {
                              showMessage(
                                context,
                                'Copied sanitized diagnostics (no vault data or keys).',
                              );
                            }
                          },
                        ),
                        _SettingsRow(
                          icon: CupertinoIcons.doc_plaintext,
                          iconBg: tf.surfaceSubtle,
                          iconFg: tf.inkPrimary,
                          title: 'Open-source licences',
                          onTap: () => showLicensePage(
                            context: context,
                            applicationName: 'Twofold',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    InsetGroup(
                      children: [
                        InkWell(
                          onTap: () => _deleteEverything(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            child: Center(
                              child: Text(
                                'Remove Twofold from this phone',
                                style: TextStyle(
                                  color: tf.danger,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAutoLock(BuildContext context) async {
    final app = AppScope.read(context);
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Lock when I leave the app'),
        children: [
          RadioGroup<int>(
            groupValue: app.settings.autoLockSeconds,
            onChanged: (v) => Navigator.pop(context, v),
            child: Column(
              children: [
                for (final e in _lockChoices.entries)
                  RadioListTile<int>(value: e.key, title: Text(e.value)),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null) await app.setAutoLock(picked);
  }

  Future<void> _changePassword(BuildContext context) async {
    final app = AppScope.read(context);
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangePasswordDialog(app: app),
    );
    if (changed == true && context.mounted) {
      showMessage(context, 'Master password changed.');
    }
  }

  Future<void> _newRecoveryKit(BuildContext context) async {
    final app = AppScope.read(context);
    final ok = await confirm(
      context,
      title: 'Make a new recovery kit?',
      message: 'Your old printed recovery key will stop working. Print the new one before you leave the next screen.',
      action: 'Make new kit',
    );
    if (!ok || !context.mounted) return;
    final key = await app.newRecoveryKey();
    if (context.mounted) {
      await Navigator.push(
        context,
        appRoute<void>(RecoveryKitScreen(firstTime: false, recoveryKey: key)),
      );
    }
  }

  Future<void> _exportBackup(BuildContext context) async {
    final app = AppScope.read(context);
    final origin = shareOrigin(context);
    try {
      final bytes = await app.backupBytes();
      final now = DateTime.now();
      final name =
          'twofold-backup-${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';
      await app.whileAway(
        () => SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(bytes, mimeType: 'application/json', name: name),
            ],
            fileNameOverrides: [name],
            sharePositionOrigin: origin,
          ),
        ),
      );
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _rename(BuildContext context) async {
    final app = AppScope.read(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameVaultDialog(initial: app.vault!.roster.vaultName),
    );
    if (name != null && name.isNotEmpty) await app.renameVault(name);
  }

  Future<void> _deleteEverything(BuildContext context) async {
    final app = AppScope.read(context);
    final ok = await confirm(
      context,
      title: 'Remove Twofold from this phone?',
      message:
          'This deletes the vault, your keys and settings from this phone. Other family phones keep their copy. '
          'Without a backup or another paired phone, this can\'t be undone.',
      action: 'Remove everything',
      destructive: true,
    );
    if (ok) await app.deleteEverything();
  }

  Future<void> _testRecoveryKey(BuildContext context) async {
    final app = AppScope.read(context);
    await showDialog<void>(
      context: context,
      builder: (_) => _TestRecoveryKeyDialog(app: app),
    );
  }
}

class _VaultHealthCard extends StatelessWidget {
  const _VaultHealthCard({
    required this.biometricsOn,
    required this.backupOn,
    required this.autoLockLabel,
  });

  final bool biometricsOn;
  final bool backupOn;
  final String autoLockLabel;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tf.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tf.hairline),
        boxShadow: [
          BoxShadow(
            color: tf.shadow,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: CupertinoIcons.lock_shield_fill,
                backgroundColor: tf.okSoft,
                iconColor: tf.ok,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vault protection',
                      style: TextStyle(
                        color: tf.inkPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Argon2id · X25519 · XChaCha20-Poly1305',
                      style: monoStyle(
                        context,
                        size: 11,
                        color: tf.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: 'Auto-lock: $autoLockLabel',
                color: tf.ok,
                backgroundColor: tf.okSoft,
              ),
              StatusPill(
                label: biometricsOn ? 'Biometrics on' : 'Password unlock',
                color: biometricsOn ? tf.ok : tf.inkSecondary,
                backgroundColor: biometricsOn ? tf.okSoft : tf.surfaceSubtle,
              ),
              StatusPill(
                label: backupOn ? 'Drive backup on' : 'Local only',
                color: backupOn ? tf.ok : tf.gold,
                backgroundColor: backupOn ? tf.okSoft : tf.goldSoft,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    this.subtitle,
    this.subtitleIsError = false,
    this.external = false,
    this.busy = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String? subtitle;
  final bool subtitleIsError;
  final bool external;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            busy
                ? SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tf.accent,
                        ),
                      ),
                    ),
                  )
                : IconBadge(
                    icon: icon,
                    backgroundColor: iconBg,
                    iconColor: iconFg,
                    size: 32,
                    iconSize: 16,
                  ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: subtitleIsError ? tf.danger : tf.inkSecondary,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              external
                  ? CupertinoIcons.arrow_up_right
                  : CupertinoIcons.chevron_right,
              size: 16,
              color: tf.inkTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.app});

  final AppController app;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return AlertDialog(
      title: const Text('Change master password'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PasswordField(controller: _current, label: 'Current password'),
            const SizedBox(height: 12),
            PasswordField(
              controller: _next,
              label: 'New password',
              validator: validateNewPassword,
            ),
            PasswordStrengthBar(controller: _next),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: tf.danger)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _busy
              ? null
              : () async {
                  if (!_form.currentState!.validate()) return;
                  setState(() {
                    _busy = true;
                    _error = null;
                  });
                  try {
                    await widget.app.changePassword(_current.text, _next.text);
                    if (context.mounted) Navigator.pop(context, true);
                  } on Object catch (e) {
                    if (mounted) {
                      setState(() {
                        _busy = false;
                        _error = formatError(e);
                      });
                    }
                  }
                },
          child: _busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tf.accentFg,
                  ),
                )
              : const Text('Change'),
        ),
      ],
    );
  }
}

class _RenameVaultDialog extends StatefulWidget {
  const _RenameVaultDialog({required this.initial});

  final String initial;

  @override
  State<_RenameVaultDialog> createState() => _RenameVaultDialogState();
}

class _RenameVaultDialogState extends State<_RenameVaultDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename vault'),
    content: TextField(controller: _controller, autofocus: true),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        child: const Text('Save'),
      ),
    ],
  );
}

class _TestRecoveryKeyDialog extends StatefulWidget {
  const _TestRecoveryKeyDialog({required this.app});

  final AppController app;

  @override
  State<_TestRecoveryKeyDialog> createState() => _TestRecoveryKeyDialogState();
}

class _TestRecoveryKeyDialogState extends State<_TestRecoveryKeyDialog> {
  final _controller = TextEditingController();
  String? _feedback;
  bool _ok = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return AlertDialog(
      title: const Text('Test recovery key'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter the key from your printed kit to verify it unlocks this phone.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            minLines: 2,
            maxLines: 3,
            style: monoStyle(context, size: 15, weight: FontWeight.w600),
            decoration: const InputDecoration(
              labelText: 'Recovery key',
              helperText: 'Dashes and spaces are optional.',
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 12),
            Text(
              _feedback!,
              style: TextStyle(
                color: _ok ? tf.ok : tf.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () {
            try {
              widget.app.verifyRecoveryKey(_controller.text);
              HapticFeedback.mediumImpact();
              setState(() {
                _ok = true;
                _feedback = 'Your recovery key works.';
              });
            } on Object catch (e) {
              HapticFeedback.heavyImpact();
              setState(() {
                _ok = false;
                _feedback = formatError(e);
              });
            }
          },
          child: const Text('Verify'),
        ),
      ],
    );
  }
}
