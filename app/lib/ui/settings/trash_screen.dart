import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../app_scope.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final trash = app.vault!.trash;
    final canEdit = app.vault!.myRole.canEdit;

    return TfPage(
      title: 'Trash',
      previousPageTitle: 'Settings',
      slivers: [
        SliverResponsive(
          sliver: SliverToBoxAdapter(
            child: trash.isEmpty
                ? const EmptyState(
                    icon: CupertinoIcons.trash,
                    title: 'The trash is empty.',
                    message:
                        'Deleted items stay here for 30 days on every family '
                        'phone, so you can bring them back.',
                  )
                : TfSection(
                    topGap: 8,
                    footer:
                        'Items stay here for 30 days on every family phone, '
                        'then they\'re removed for good.',
                    children: [
                      for (final item in trash)
                        TfRow(
                          leading: TemplateBadge(template: item.template),
                          title: item.title.isEmpty
                              ? item.template.label
                              : item.title,
                          subtitle: 'Deleted ${timeAgo(item.deletedAt!)}',
                          accessory: TfAccessory.none,
                          onTap: canEdit ? () => _actions(context, item) : null,
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _actions(BuildContext context, VaultItem item) async {
    final app = AppScope.read(context);
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(item.title.isEmpty ? item.template.label : item.title),
        actions: [
          CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, 'restore'),
            child: const Text('Restore'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'delete'),
            child: const Text('Delete for good'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (!context.mounted) return;
    try {
      if (choice == 'restore') {
        HapticFeedback.mediumImpact();
        await app.restoreItem(item.id);
        if (context.mounted) showMessage(context, 'Restored.');
      } else if (choice == 'delete') {
        final ok = await confirm(
          context,
          title: 'Delete for good?',
          message: 'It will be deleted from every family phone.',
          action: 'Delete',
          destructive: true,
        );
        if (ok) await app.purgeItem(item.id);
      }
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}
