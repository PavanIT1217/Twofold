import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../app_scope.dart';
import '../../data/readiness.dart';
import '../home/vault_tab.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// One item in a grouped list. Long-press for quick actions.
class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    this.onTap,
    this.showType = true,
  });

  final VaultItem item;
  final VoidCallback? onTap;

  /// Hide the item type where the list is already one type (e.g. a category).
  final bool showType;

  @override
  Widget build(BuildContext context) {
    final template = item.template;
    final summary = itemSummary(item);
    final subtitle = [if (showType) template.label, ?summary].join(' · ');
    return TfRow(
      leading: TemplateBadge(template: template),
      title: item.title.isEmpty ? template.label : item.title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      maxSubtitleLines: 1,
      trailing: item.pinned
          ? Icon(CupertinoIcons.pin_fill, size: 14, color: context.tf.gold)
          : null,
      onTap: onTap ?? () => openItem(context, item),
      onLongPress: () => showItemActions(context, item),
    );
  }
}

/// Quick actions for an item: pin, copy its main detail, or trash it.
Future<void> showItemActions(BuildContext context, VaultItem item) async {
  HapticFeedback.mediumImpact();
  final app = AppScope.read(context);
  final canEdit = app.vault?.myRole.canEdit ?? false;
  final summary = itemSummary(item);
  final choice = await showCupertinoModalPopup<String>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      title: Text(item.title.isEmpty ? item.template.label : item.title),
      actions: [
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context, 'open'),
          child: const Text('Open'),
        ),
        if (summary != null)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'copy'),
            child: Text('Copy "$summary"', overflow: TextOverflow.ellipsis),
          ),
        if (canEdit)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'pin'),
            child: Text(item.pinned ? 'Unpin' : 'Pin to the top'),
          ),
        if (canEdit)
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'trash'),
            child: const Text('Move to trash'),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  try {
    switch (choice) {
      case 'open':
        openItem(context, item);
      case 'copy':
        await app.clipboard.copy(summary!);
        if (context.mounted) showMessage(context, 'Copied');
      case 'pin':
        await app.saveItem(item.copyWith(pinned: !item.pinned));
      case 'trash':
        final ok = await confirm(
          context,
          title: 'Move to trash?',
          message:
              'It stays in the trash for 30 days on every family phone, then '
              'it\'s deleted.',
          action: 'Move to trash',
          destructive: true,
        );
        if (ok) await app.trashItem(item.id);
    }
  } on Object catch (e) {
    if (context.mounted) showError(context, e);
  }
}
