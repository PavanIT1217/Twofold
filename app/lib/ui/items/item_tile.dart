import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../home/vault_tab.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    this.onTap,
    this.grouped = false,
  });

  final VaultItem item;
  final VoidCallback? onTap;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final template = item.template;
    final row = InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        (onTap ?? () => openItem(context, item))();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryBadge(category: template.category, size: 40, iconSize: 18),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title.isEmpty ? template.label : item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tf.inkPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ),
                      if (item.pinned) ...[
                        const SizedBox(width: 6),
                        Icon(CupertinoIcons.pin_fill, size: 13, color: tf.gold),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          template.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tf.inkSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      if (item.attachments.isNotEmpty) ...[
                        Text(
                          ' · ',
                          style: TextStyle(
                            color: tf.inkTertiary,
                            fontSize: 12.5,
                          ),
                        ),
                        Icon(
                          CupertinoIcons.paperclip,
                          size: 12.5,
                          color: tf.inkSecondary,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${item.attachments.length}',
                          style: monoStyle(
                            context,
                            size: 12,
                            color: tf.inkSecondary,
                          ),
                        ),
                      ],
                      Text(
                        ' · ${timeAgo(item.updatedAt)}',
                        style: TextStyle(color: tf.inkTertiary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(CupertinoIcons.chevron_right, size: 16, color: tf.inkTertiary),
          ],
        ),
      ),
    );

    if (grouped) return row;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: tf.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tf.hairline),
          boxShadow: [
            BoxShadow(
              color: tf.shadow,
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(18), child: row),
      ),
    );
  }
}
