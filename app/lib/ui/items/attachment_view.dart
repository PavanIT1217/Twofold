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
  const AttachmentTile({super.key, required this.attachment, this.onRemove});

  final Attachment attachment;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final kb = (attachment.size / 1024).ceil();
    final sizeLabel = kb > 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '$kb KB';
    final kind = attachment.isPdf
        ? 'PDF'
        : attachment.isImage
        ? 'Image'
        : 'File';
    return TfRow(
      leading: TfIconTile(
        icon: attachment.isImage
            ? CupertinoIcons.photo_fill
            : attachment.isPdf
            ? CupertinoIcons.doc_richtext
            : CupertinoIcons.doc_fill,
        color: attachment.isPdf
            ? TfTint.red(context)
            : attachment.isImage
            ? TfTint.orange(context)
            : TfTint.gray(context),
      ),
      title: attachment.name,
      subtitle: '$kind · $sizeLabel',
      maxSubtitleLines: 1,
      accessory: onRemove == null ? TfAccessory.chevron : TfAccessory.none,
      trailing: onRemove == null
          ? null
          : CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              onPressed: onRemove,
              child: Semantics(
                label: 'Remove ${attachment.name}',
                child: Icon(
                  CupertinoIcons.minus_circle_fill,
                  size: 22,
                  color: tf.danger,
                ),
              ),
            ),
      onTap: () => Navigator.push(
        context,
        appRoute<void>(AttachmentScreen(attachment: attachment)),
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
            _ => const Center(child: CupertinoActivityIndicator()),
          },
        );
      },
    );
  }
}
