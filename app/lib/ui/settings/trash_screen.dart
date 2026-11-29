import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final trash = app.vault!.trash;
    final canEdit = app.vault!.myRole.canEdit;

    return Scaffold(
      appBar: AppBar(title: const Text('Trash')),
      body: ResponsiveBody(
        child: trash.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconBadge(
                        icon: CupertinoIcons.trash,
                        backgroundColor: tf.surfaceSubtle,
                        iconColor: tf.inkTertiary,
                        size: 56,
                        iconSize: 26,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'The trash is empty.',
                        style: TextStyle(
                          color: tf.inkSecondary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Text(
                      'Items stay here for 30 days on every family phone before they are permanently removed.',
                      style: TextStyle(
                        color: tf.inkSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                  InsetGroup(
                    dividerIndent: 68,
                    children: [
                      for (final item in trash)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              CategoryBadge(
                                category: item.template.category,
                                size: 40,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title.isEmpty
                                          ? item.template.label
                                          : item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: tf.inkPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Deleted ${timeAgo(item.deletedAt!)}',
                                      style: TextStyle(
                                        color: tf.inkSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (canEdit)
                                PopupMenuButton<String>(
                                  icon: Icon(
                                    CupertinoIcons.ellipsis,
                                    color: tf.inkSecondary,
                                  ),
                                  onSelected: (v) async {
                                    if (v == 'restore') {
                                      HapticFeedback.mediumImpact();
                                      await app.restoreItem(item.id);
                                    }
                                    if (v == 'delete' && context.mounted) {
                                      final ok = await confirm(
                                        context,
                                        title: 'Delete for good?',
                                        message: 'It will be deleted from every family phone.',
                                        action: 'Delete',
                                        destructive: true,
                                      );
                                      if (ok) await app.purgeItem(item.id);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                      value: 'restore',
                                      child: Text('Restore'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        'Delete for good',
                                        style: TextStyle(color: tf.danger),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
