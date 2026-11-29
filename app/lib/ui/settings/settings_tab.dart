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

  static const lockChoices = {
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
    final apple = isApple(context);
    final isOwner = vault.myRole == Role.owner;

    final fileBackup = TfRow(
      leading: TfIconTile(
        icon: CupertinoIcons.folder_fill,
        color: TfTint.blue(context),
      ),
      title: 'Save a backup file',
      subtitle: apple
          ? 'Encrypted. Keep it in iCloud Drive or Files.'
          : 'Encrypted. Keep it in Files or on a USB drive.',
      onTap: () => _exportBackup(context),
    );
    final driveRows = [
      TfRow(
        leading: TfIconTile(
          icon: CupertinoIcons.cloud_fill,
          color: TfTint.teal(context),
        ),
        title: 'Back up to Google Drive',
        subtitle: s.driveBackup
            ? (s.lastBackupAt == null
                  ? 'Not backed up yet'
                  : 'Last backup ${timeAgo(s.lastBackupAt!)}')
            : 'Daily, into a private folder only Twofold can open',
        accessory: TfAccessory.none,
        trailing: Switch.adaptive(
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
      ),
      if (s.driveBackup)
        TfRow(
          leading: app.backingUp
              ? const SizedBox(
                  width: 30,
                  child: CupertinoActivityIndicator(radius: 9),
                )
              : TfIconTile(
                  icon: CupertinoIcons.arrow_clockwise,
                  color: TfTint.green(context),
                ),
          title: 'Back up now',
          subtitle: app.lastBackupError,
          subtitleColor: tf.danger,
          accessory: TfAccessory.none,
          tinted: true,
          onTap: app.backingUp ? null : () => app.backupNow(),
        ),
    ];

    return TfPage(
      title: 'Settings',
      isTabRoot: true,
      bottomPadding: 110,
      slivers: [
        SliverResponsive(
          sliver: SliverList.list(
            children: [
              _ProfileCard(
                name: app.myName,
                vaultName: vault.roster.vaultName,
                role: vault.myRole,
              ),
              TfSection(
                header: 'Security',
                footer:
                    'Everything in Twofold is encrypted on this phone. Nobody '
                    'else, including us, can read it.',
                children: [
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.lock_fill,
                      color: TfTint.graphite(context),
                    ),
                    title: 'Auto-lock',
                    value: _shortLock(s.autoLockSeconds),
                    onTap: () => _pickAutoLock(context),
                  ),
                  FutureBuilder<(bool, String)>(
                    future: _biometricInfo(app),
                    builder: (context, snap) {
                      final available = snap.data?.$1;
                      final name =
                          snap.data?.$2 ?? (apple ? 'Face ID' : 'Fingerprint');
                      return TfRow(
                        leading: TfIconTile(
                          icon: apple
                              ? CupertinoIcons.viewfinder
                              : Icons.fingerprint,
                          color: TfTint.green(context),
                        ),
                        title: 'Unlock with $name',
                        subtitle: available == false
                            ? 'Set up $name in your phone\'s Settings first'
                            : null,
                        accessory: TfAccessory.none,
                        trailing: Switch.adaptive(
                          value: s.biometrics,
                          onChanged: available == true
                              ? (on) async {
                                  HapticFeedback.selectionClick();
                                  try {
                                    await app.setBiometrics(on);
                                  } on Object catch (e) {
                                    if (context.mounted) showError(context, e);
                                  }
                                }
                              : null,
                        ),
                      );
                    },
                  ),
                  TfRow(
                    leading: TfIconTile(
                      icon: Icons.password_rounded,
                      color: TfTint.indigo(context),
                    ),
                    title: 'Change master password',
                    onTap: () => Navigator.push(
                      context,
                      appRoute<void>(const ChangePasswordScreen(), modal: true),
                    ),
                  ),
                ],
              ),
              TfSection(
                header: 'Recovery kit',
                footer:
                    'Your printed recovery key is the only way back in if you '
                    'forget your master password.',
                children: [
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.checkmark_seal_fill,
                      color: TfTint.green(context),
                    ),
                    title: 'Test my recovery key',
                    onTap: () => Navigator.push(
                      context,
                      appRoute<void>(
                        const TestRecoveryKeyScreen(),
                        modal: true,
                      ),
                    ),
                  ),
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.doc_text_fill,
                      color: TfTint.amber(context),
                    ),
                    title: 'Make a new recovery kit',
                    subtitle: 'Your old printed kit stops working',
                    onTap: () => _newRecoveryKit(context),
                  ),
                ],
              ),
              TfSection(
                header: 'Backup',
                footer:
                    'Backups are encrypted before they leave this phone. You '
                    'need your master password or recovery key to restore one.',
                children: apple
                    ? [fileBackup, ...driveRows]
                    : [...driveRows, fileBackup],
              ),
              TfSection(
                header: 'Vault',
                children: [
                  if (isOwner)
                    TfRow(
                      leading: TfIconTile(
                        icon: CupertinoIcons.pencil,
                        color: TfTint.orange(context),
                      ),
                      title: 'Vault name',
                      value: vault.roster.vaultName,
                      onTap: () => _rename(context),
                    ),
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.trash_fill,
                      color: TfTint.red(context),
                    ),
                    title: 'Trash',
                    value: '${vault.trash.length}',
                    onTap: () => Navigator.push(
                      context,
                      appRoute<void>(const TrashScreen()),
                    ),
                  ),
                ],
              ),
              TfSection(
                header: 'About',
                children: [
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.lock_shield_fill,
                      color: TfTint.blue(context),
                    ),
                    title: 'How Twofold keeps things private',
                    accessory: TfAccessory.external,
                    onTap: () => openExternalUri(
                      context,
                      Uri.parse('https://twofold.webappslab.com/security.html'),
                    ),
                  ),
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.hand_raised_fill,
                      color: TfTint.blue(context),
                    ),
                    title: 'Privacy policy',
                    accessory: TfAccessory.external,
                    onTap: () => openExternalUri(
                      context,
                      Uri.parse('https://twofold.webappslab.com/privacy.html'),
                    ),
                  ),
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.question,
                      color: TfTint.blue(context),
                    ),
                    title: 'Support & FAQ',
                    accessory: TfAccessory.external,
                    onTap: () => openExternalUri(
                      context,
                      Uri.parse('https://twofold.webappslab.com/support.html'),
                    ),
                  ),
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.doc_on_clipboard_fill,
                      color: TfTint.gray(context),
                    ),
                    title: 'Copy diagnostics',
                    subtitle: 'For support. Contains no vault data or keys.',
                    accessory: TfAccessory.none,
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
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.doc_plaintext,
                      color: TfTint.gray(context),
                    ),
                    title: 'Open-source licences',
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Twofold',
                    ),
                  ),
                ],
              ),
              TfSection(
                footer:
                    'Removes the vault and your keys from this phone only. '
                    'Other family phones keep their copy.',
                children: [
                  TfRow(
                    title: 'Remove Twofold from this phone',
                    destructive: true,
                    centered: true,
                    accessory: TfAccessory.none,
                    onTap: () => _deleteEverything(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Future<(bool, String)> _biometricInfo(AppController app) async =>
      (await app.biometricsAvailable(), await app.biometricName());

  static String _shortLock(int seconds) => switch (seconds) {
    0 => 'Immediately',
    30 => '30 seconds',
    60 => '1 minute',
    300 => '5 minutes',
    900 => '15 minutes',
    _ => '$seconds seconds',
  };

  Future<void> _pickAutoLock(BuildContext context) async {
    final app = AppScope.read(context);
    final picked = await Navigator.push<int>(
      context,
      appRoute(
        ChoiceScreen<int>(
          title: 'Auto-lock',
          footer:
              'How long Twofold can stay in the background before it locks '
              'and asks for your password or Face ID again.',
          choices: lockChoices,
          selected: app.settings.autoLockSeconds,
        ),
      ),
    );
    if (picked != null) await app.setAutoLock(picked);
  }

  Future<void> _newRecoveryKit(BuildContext context) async {
    final app = AppScope.read(context);
    final ok = await confirm(
      context,
      title: 'Make a new recovery kit?',
      message:
          'Your old printed recovery key will stop working. Print the new one '
          'before you leave the next screen.',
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
    final name = await promptText(
      context,
      title: 'Vault name',
      message: 'Everyone in the family sees this name.',
      initial: app.vault!.roster.vaultName,
    );
    if (name != null && name.isNotEmpty) await app.renameVault(name);
  }

  Future<void> _deleteEverything(BuildContext context) async {
    final app = AppScope.read(context);
    final ok = await confirm(
      context,
      title: 'Remove Twofold from this phone?',
      message:
          'This deletes the vault, your keys and settings from this phone. '
          'Other family phones keep their copy. Without a backup or another '
          'paired phone, this can\'t be undone.',
      action: 'Remove everything',
      destructive: true,
    );
    if (ok) await app.deleteEverything();
  }
}

/// The person and vault at the top of Settings, like the account row in
/// iOS Settings.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.vaultName,
    required this.role,
  });

  final String name;
  final String vaultName;
  final Role role;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TfCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Row(
          children: [
            MemberAvatar(name: name, size: 58),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: context.type.title2),
                  const SizedBox(height: 2),
                  Text(
                    '${role.label} of $vaultName',
                    style: context.type.subheadSecondary,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(CupertinoIcons.lock_fill, size: 13, color: tf.ok),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Encrypted on this phone',
                          style: context.type.footnote.copyWith(
                            color: tf.ok,
                            fontWeight: FontWeight.w600,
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
    );
  }
}

/// A round avatar with the person's initial, coloured by their name.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  static const _gradients = [
    [Color(0xFF5E9BFF), Color(0xFF2D5BD0)],
    [Color(0xFFFFB259), Color(0xFFE8752A)],
    [Color(0xFF6FD69C), Color(0xFF239C62)],
    [Color(0xFFC88BFF), Color(0xFF8A4FD8)],
    [Color(0xFFFF8FA6), Color(0xFFE0406A)],
    [Color(0xFF6ED3E0), Color(0xFF2397AE)],
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final g = _gradients[name.hashCode.abs() % _gradients.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: g,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A list of options with a checkmark, as in iOS Settings.
class ChoiceScreen<T> extends StatelessWidget {
  const ChoiceScreen({
    super.key,
    required this.title,
    required this.choices,
    required this.selected,
    this.footer,
  });

  final String title;
  final Map<T, String> choices;
  final T selected;
  final String? footer;

  @override
  Widget build(BuildContext context) => TfPage(
    title: title,
    largeTitle: false,
    previousPageTitle: 'Settings',
    slivers: [
      SliverResponsive(
        sliver: SliverToBoxAdapter(
          child: TfSection(
            footer: footer,
            children: [
              for (final e in choices.entries)
                TfRow(
                  title: e.value,
                  accessory: e.key == selected
                      ? TfAccessory.check
                      : TfAccessory.none,
                  onTap: () => Navigator.pop(context, e.key),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await app.changePassword(_current.text, _next.text);
      HapticFeedback.mediumImpact();
      navigator.pop();
      if (mounted) showMessage(context, 'Master password changed.');
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) => TfPage(
    title: 'Master password',
    largeTitle: false,
    leading: TfNavTextButton(
      label: 'Cancel',
      onPressed: () => Navigator.pop(context),
    ),
    actions: [
      _busy
          ? const CupertinoActivityIndicator()
          : TfNavTextButton(label: 'Change', bold: true, onPressed: _save),
    ],
    slivers: [
      SliverResponsive(
        maxWidth: 560,
        sliver: SliverToBoxAdapter(
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                children: [
                  TfSection(
                    children: [
                      PasswordField(
                        controller: _current,
                        label: 'Current password',
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                      ),
                    ],
                  ),
                  TfSection(
                    footer:
                        'Use at least 10 characters. Four random words, like '
                        '"mango bridge river lantern", are easy to type and '
                        'hard to guess.',
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          children: [
                            PasswordField(
                              controller: _next,
                              label: 'New password',
                              validator: validateNewPassword,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.next,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: PasswordStrengthBar(controller: _next),
                            ),
                          ],
                        ),
                      ),
                      PasswordField(
                        controller: _repeat,
                        label: 'Repeat new password',
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) => v != _next.text
                            ? 'The passwords don\'t match'
                            : null,
                        onSubmitted: (_) => _save(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class TestRecoveryKeyScreen extends StatefulWidget {
  const TestRecoveryKeyScreen({super.key});

  @override
  State<TestRecoveryKeyScreen> createState() => _TestRecoveryKeyScreenState();
}

class _TestRecoveryKeyScreenState extends State<TestRecoveryKeyScreen> {
  final _controller = TextEditingController();
  String? _feedback;
  bool _ok = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify(AppController app) {
    try {
      app.verifyRecoveryKey(_controller.text);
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
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final app = AppScope.read(context);
    return TfPage(
      title: 'Test recovery key',
      largeTitle: false,
      leading: TfNavTextButton(
        label: 'Close',
        onPressed: () => Navigator.pop(context),
      ),
      slivers: [
        SliverResponsive(
          maxWidth: 560,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TfSection(
                  footer:
                      'Type the key from your printed kit. Dashes and spaces '
                      'are optional. Nothing changes; this only checks it.',
                  children: [
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.characters,
                      minLines: 2,
                      maxLines: 3,
                      style: monoStyle(context, size: 16),
                      onSubmitted: (_) => _verify(app),
                      decoration: const InputDecoration(
                        labelText: 'Recovery key',
                      ),
                    ),
                  ],
                ),
                if (_feedback != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 16, 32, 0),
                    child: Row(
                      children: [
                        Icon(
                          _ok
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.xmark_circle_fill,
                          color: _ok ? tf.ok : tf.danger,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _feedback!,
                            style: context.type.headline.copyWith(
                              color: _ok ? tf.ok : tf.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                  child: FilledButton(
                    onPressed: () => _verify(app),
                    child: const Text('Verify'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
