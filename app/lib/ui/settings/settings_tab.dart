import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_controller.dart';
import '../../data/models.dart';
import '../app_scope.dart';
import '../onboarding/recovery_kit_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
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
    final vault = app.vault!;
    final s = app.settings;
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings', style: displaySerif(context, size: 26)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          const SectionHeader('Security'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Lock when I leave the app'),
                  subtitle: Text(
                    _lockChoices[s.autoLockSeconds] ??
                        '${s.autoLockSeconds} seconds',
                  ),
                  onTap: () => _pickAutoLock(context),
                ),
                FutureBuilder<bool>(
                  future: app.biometricsAvailable(),
                  builder: (context, snap) => SwitchListTile(
                    secondary: const Icon(Icons.fingerprint),
                    title: const Text('Unlock with fingerprint or face'),
                    subtitle: Text(
                      snap.data == false
                          ? 'Not set up on this phone'
                          : 'Your master password still works too',
                    ),
                    value: s.biometrics,
                    onChanged: snap.data == true
                        ? (on) async {
                            try {
                              await app.setBiometrics(on);
                            } on Object catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          }
                        : null,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.password),
                  title: const Text('Change master password'),
                  onTap: () => _changePassword(context),
                ),
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('Make a new recovery kit'),
                  subtitle: const Text('Your old printed kit stops working'),
                  onTap: () => _newRecoveryKit(context),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('Test my recovery key'),
                  subtitle: const Text(
                    'Check that your printed kit still works',
                  ),
                  onTap: () => _testRecoveryKey(context),
                ),
              ],
            ),
          ),
          const SectionHeader('Backup'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.cloud_outlined),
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
                    try {
                      await app.setDriveBackup(on);
                    } on Object catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
                if (s.driveBackup)
                  ListTile(
                    leading: app.backingUp
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.backup_outlined),
                    title: const Text('Back up now'),
                    subtitle: app.lastBackupError == null
                        ? null
                        : Text(
                            app.lastBackupError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                    onTap: app.backingUp ? null : () => app.backupNow(),
                  ),
                ListTile(
                  leading: const Icon(Icons.save_alt),
                  title: const Text('Save a backup file'),
                  subtitle: const Text(
                    'Encrypted. Keep it somewhere safe, like a USB drive.',
                  ),
                  onTap: () => _exportBackup(context),
                ),
              ],
            ),
          ),
          const SectionHeader('Vault'),
          Card(
            child: Column(
              children: [
                if (vault.myRole == Role.owner)
                  ListTile(
                    leading: const Icon(Icons.drive_file_rename_outline),
                    title: const Text('Rename vault'),
                    subtitle: Text(vault.roster.vaultName),
                    onTap: () => _rename(context),
                  ),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Trash'),
                  subtitle: Text(
                    '${vault.trash.length} ${vault.trash.length == 1 ? 'item' : 'items'} · emptied after 30 days',
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const TrashScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.public),
                  title: const Text('twofold.webappslab.com'),
                  subtitle: const Text('How Twofold works and security model'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => openExternalUri(
                    context,
                    Uri.parse('https://twofold.webappslab.com'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => openExternalUri(
                    context,
                    Uri.parse('https://twofold.webappslab.com/privacy.html'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Support & FAQ'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => openExternalUri(
                    context,
                    Uri.parse('https://twofold.webappslab.com/support.html'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('Copy diagnostics'),
                  subtitle: const Text(
                    'Sanitized status for support — no vault data or keys',
                  ),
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
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Open-source licences'),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Twofold',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _deleteEverything(context),
            child: const Text('Remove Twofold from this phone'),
          ),
        ],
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
        MaterialPageRoute<void>(
          builder: (_) => RecoveryKitScreen(firstTime: false, recoveryKey: key),
        ),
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
  Widget build(BuildContext context) => AlertDialog(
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
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Change'),
      ),
    ],
  );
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
  Widget build(BuildContext context) => AlertDialog(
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
              color: _ok
                  ? Colors.green.shade700
                  : Theme.of(context).colorScheme.error,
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
        onPressed: () {
          try {
            widget.app.verifyRecoveryKey(_controller.text);
            setState(() {
              _ok = true;
              _feedback = 'Your recovery key works.';
            });
          } on Object catch (e) {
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
