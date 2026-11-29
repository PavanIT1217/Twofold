import 'package:file_selector/file_selector.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// Puts a backup back on this phone, from Google Drive or a backup file.
/// After that the user unlocks with the master password or recovery key.
class RestoreScreen extends StatelessWidget {
  const RestoreScreen({super.key});

  Future<void> _fromDrive(BuildContext context) async {
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    try {
      final bytes = await app.downloadDriveBackup();
      if (bytes == null) {
        if (context.mounted) {
          showMessage(
            context,
            'No Twofold backup found in that Google account.',
          );
        }
        return;
      }
      await app.restoreBackup(bytes);
      navigator.popUntil((r) => r.isFirst);
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _fromFile(BuildContext context) async {
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    try {
      final file = await app.whileAway(
        () => openFile(
          acceptedTypeGroups: const [
            XTypeGroup(
              label: 'Twofold backup',
              extensions: ['json'],
              mimeTypes: ['application/json'],
            ),
          ],
        ),
      );
      if (file == null) return;
      await app.restoreBackup(await file.readAsBytes());
      navigator.popUntil((r) => r.isFirst);
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 560,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              Text('Restore a backup', style: displaySerif(context, size: 34)),
              const SizedBox(height: 8),
              Text(
                'Your backup is encrypted. After restoring, unlock it with your master password '
                'or the recovery key from your printed kit.',
                style: TextStyle(
                  color: tf.inkSecondary,
                  fontSize: 15.5,
                  height: 1.48,
                ),
              ),
              const SizedBox(height: 28),
              BusyButton(
                label: 'From Google Drive',
                icon: CupertinoIcons.cloud_download,
                onPressed: () => _fromDrive(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _fromFile(context),
                icon: const Icon(CupertinoIcons.folder_open, size: 19),
                label: const Text('From a backup file'),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tf.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tf.hairline),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                      icon: CupertinoIcons.person_2_fill,
                      backgroundColor: tf.accentSoft,
                      iconColor: tf.accent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Lost your phone but your partner still has theirs? You can also set this phone up '
                        'fresh with "Join my family\'s vault" and pair again.',
                        style: TextStyle(
                          color: tf.inkSecondary,
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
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
}
