import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

class AttachmentTile extends StatelessWidget {
  const AttachmentTile({
    super.key,
    required this.attachment,
    this.onRemove,
    this.grouped = false,
  });

  final Attachment attachment;
  final VoidCallback? onRemove;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final kb = (attachment.size / 1024).ceil();
    final sizeLabel = kb > 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '$kb KB';
    final badgeBg = attachment.isPdf
        ? tf.dangerSoft
        : attachment.isImage
        ? tf.accentSoft
        : tf.surfaceSubtle;
    final badgeFg = attachment.isPdf
        ? tf.danger
        : attachment.isImage
        ? tf.accent
        : tf.inkSecondary;

    final row = InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          appRoute<void>(AttachmentScreen(attachment: attachment)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            IconBadge(
              icon: attachment.isImage
                  ? CupertinoIcons.photo
                  : attachment.isPdf
                  ? CupertinoIcons.doc_text_fill
                  : CupertinoIcons.doc_fill,
              backgroundColor: badgeBg,
              iconColor: badgeFg,
              size: 40,
              iconSize: 19,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attachment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${attachment.isPdf
                        ? 'PDF'
                        : attachment.isImage
                        ? 'Image'
                        : 'File'} · $sizeLabel',
                    style: monoStyle(context, size: 12, color: tf.inkSecondary),
                  ),
                ],
              ),
            ),
            if (onRemove != null)
              IconButton(
                icon: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 20,
                  color: tf.inkTertiary,
                ),
                tooltip: 'Remove',
                onPressed: onRemove,
              )
            else
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: tf.inkTertiary,
              ),
          ],
        ),
      ),
    );

    if (grouped) return row;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: tf.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tf.hairline),
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(18), child: row),
      ),
    );
  }
}

/// Decrypts and shows an attachment in memory. Nothing is written to disk
/// unless the user chooses to share or print it.
class AttachmentScreen extends StatelessWidget {
  const AttachmentScreen({super.key, required this.attachment});

  final Attachment attachment;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final tf = context.tf;
    final darkGallery = attachment.isImage;

    return FutureBuilder<Uint8List?>(
      future: app.readAttachment(attachment),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        return Scaffold(
          backgroundColor: darkGallery ? Colors.black : tf.canvas,
          appBar: AppBar(
            backgroundColor: darkGallery ? Colors.black : tf.canvas,
            foregroundColor: darkGallery ? Colors.white : tf.inkPrimary,
            systemOverlayStyle: darkGallery ? SystemUiOverlayStyle.light : null,
            title: Text(
              attachment.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: darkGallery ? Colors.white : tf.inkPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              if (bytes != null)
                IconButton(
                  tooltip: 'Share or save',
                  icon: const Icon(CupertinoIcons.share),
                  onPressed: () async {
                    final origin = shareOrigin(context);
                    final ok = await confirm(
                      context,
                      title: 'Share a copy?',
                      message: 'The shared copy is not encrypted. Only share it with apps and people you trust.',
                      action: 'Share',
                    );
                    if (!ok) return;
                    await app.whileAway(
                      () => SharePlus.instance.share(
                        ShareParams(
                          files: [
                            XFile.fromData(
                              bytes,
                              mimeType: attachment.mime,
                              name: attachment.name,
                            ),
                          ],
                          fileNameOverrides: [attachment.name],
                          sharePositionOrigin: origin,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          body: switch (snapshot.connectionState) {
            ConnectionState.done when bytes == null => Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.wifi,
                      size: 36,
                      color: darkGallery ? Colors.white54 : tf.inkTertiary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'This document hasn\'t reached this phone yet. It arrives with the next sync.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkGallery ? Colors.white70 : tf.inkSecondary,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ConnectionState.done when attachment.isImage => InteractiveViewer(
              maxScale: 6,
              child: Center(child: Image.memory(bytes!)),
            ),
            ConnectionState.done when attachment.isPdf => PdfPreview(
              build: (_) async => bytes!,
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
              allowSharing: false,
            ),
            ConnectionState.done => Center(
              child: Text(
                'Use Share to open this file in another app.',
                style: TextStyle(color: tf.inkSecondary),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }
}
