import 'package:file_selector/file_selector.dart';
import 'package:flutter/cupertino.dart';

import '../../backup/drive_backup.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// Puts a backup back on this phone, from a backup file or Google Drive.
/// After that the user unlocks with the master password or recovery key.
class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key});

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  String? _busy;

  Future<void> _run(String which, Future<void> Function() task) async {
    if (_busy != null) return;
    setState(() => _busy = which);
    try {
      await task();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _fromDrive() => _run('drive', () async {
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    final bytes = await app.downloadDriveBackup();
    if (bytes == null) {
      if (mounted) {
        showMessage(context, 'No Twofold backup found in that Google account.');
      }
      return;
    }
    await app.restoreBackup(bytes);
    navigator.popUntil((r) => r.isFirst);
  });

  Future<void> _fromFile() => _run('file', () async {
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    final file = await app.whileAway(
      () => openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Twofold backup',
            extensions: ['json'],
            mimeTypes: ['application/json'],
            uniformTypeIdentifiers: ['public.json'],
          ),
        ],
      ),
    );
    if (file == null) return;
    await app.restoreBackup(await file.readAsBytes());
    navigator.popUntil((r) => r.isFirst);
  });

  @override
  Widget build(BuildContext context) {
    final apple = isApple(context);
    Widget spinnerOr(String which, Widget tile) => _busy == which
        ? const SizedBox(width: 30, child: CupertinoActivityIndicator())
        : tile;
    final file = TfRow(
      leading: spinnerOr(
        'file',
        TfIconTile(
          icon: CupertinoIcons.folder_fill,
          color: TfTint.blue(context),
        ),
      ),
      title: 'From a backup file',
      subtitle: apple ? 'In iCloud Drive or Files' : 'In Files or Downloads',
      onTap: _busy == null ? _fromFile : null,
    );
    final drive = TfRow(
      leading: spinnerOr(
        'drive',
        TfIconTile(
          icon: CupertinoIcons.cloud_fill,
          color: TfTint.teal(context),
        ),
      ),
      title: 'From Google Drive',
      subtitle: 'If you turned on Google Drive backup',
      onTap: _busy == null ? _fromDrive : null,
    );
    return TfPage(
      title: 'Restore a backup',
      previousPageTitle: 'Welcome',
      slivers: [
        SliverResponsive(
          maxWidth: 560,
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Text(
                  'Your backup is encrypted. After restoring, unlock it with '
                  'your master password or the recovery key from your '
                  'printed kit.',
                  style: context.type.bodySecondary,
                ),
              ),
              TfSection(
                header: 'Restore from',
                children: apple || !DriveBackup.configured
                    ? [file]
                    : [drive, file],
              ),
              TfSection(
                header: 'Lost your phone?',
                footer:
                    'If your partner still has their phone, set this one up '
                    'with "Join my family\'s vault" and pair again. You get '
                    'everything back without a backup.',
                children: const [],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
