import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/templates.dart';
import '../../services/reminders.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'attachment_view.dart';
import 'item_edit_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final item = app.vault?.item(itemId);
    if (item == null || item.deleted) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            'This item was removed.',
            style: TextStyle(color: tf.inkSecondary, fontSize: 15),
          ),
        ),
      );
    }
    final template = item.template;
    final canEdit = app.vault!.myRole.canEdit;
    final author = app.vault!.roster.members[item.updatedBy]?.name ?? 'someone';
    final catColors = template.category.colors(Theme.of(context).brightness);

    final populatedFields = [
      for (final f in template.fields)
        if ((item.fields[f.key] ?? '').isNotEmpty) f,
    ];

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (canEdit) ...[
            CircleActionButton(
              tooltip: item.pinned ? 'Unpin' : 'Pin to the top',
              icon: item.pinned ? CupertinoIcons.pin_fill : CupertinoIcons.pin,
              onPressed: () =>
                  app.saveItem(item.copyWith(pinned: !item.pinned)),
            ),
            const SizedBox(width: 8),
            CircleActionButton(
              tooltip: 'Edit',
              icon: CupertinoIcons.pencil,
              onPressed: () => Navigator.push(
                context,
                appRoute<void>(ItemEditScreen(item: item, isNew: false)),
              ),
            ),
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              icon: Icon(CupertinoIcons.ellipsis, color: tf.inkPrimary),
              onSelected: (v) async {
                if (v == 'trash') {
                  final ok = await confirm(
                    context,
                    title: 'Move to trash?',
                    message: 'It stays in the trash for 30 days on every family phone, then it\'s deleted.',
                    action: 'Move to trash',
                    destructive: true,
                  );
                  if (ok && context.mounted) {
                    await app.trashItem(item.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'trash',
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.trash, size: 17, color: tf.danger),
                      const SizedBox(width: 10),
                      Text(
                        'Move to trash',
                        style: TextStyle(
                          color: tf.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 48),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: catColors.bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(template.category.icon, size: 14, color: catColors.fg),
                    const SizedBox(width: 6),
                    Text(
                      template.label.toUpperCase(),
                      style: TextStyle(
                        color: catColors.fg,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.title.isEmpty ? template.label : item.title,
              style: displaySerif(context, size: 32),
            ),
            const SizedBox(height: 6),
            Text(
              'Updated ${timeAgo(item.updatedAt)} by $author',
              style: TextStyle(color: tf.inkSecondary, fontSize: 13),
            ),
            if (item.whatToDo.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tf.heroStart, tf.heroEnd],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: context.isDark ? 0.35 : 0.15,
                      ),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Stack(
                    children: [
                      const Positioned(
                        top: 0,
                        right: 0,
                        child: FoldedCornerAccent(size: 24, color: Brand.gold),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WHAT TO DO',
                              style: TextStyle(
                                color: tf.heroAccent,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SelectableText(
                              item.whatToDo,
                              style: TextStyle(
                                color: tf.heroFg,
                                fontSize: 15.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (populatedFields.isNotEmpty || item.custom.isNotEmpty) ...[
              SectionHeader(
                'Details',
                trailing: Text(
                  'Tap any row to copy',
                  style: TextStyle(fontSize: 11.5, color: tf.inkTertiary),
                ),
              ),
              InsetGroup(
                dividerIndent: 16,
                children: [
                  for (final f in populatedFields)
                    _FieldRow(
                      label: f.label,
                      value: item.fields[f.key]!,
                      kind: f.kind,
                      fieldKey: f.key,
                      onRenew: canEdit && f.kind == FieldKind.date
                          ? () async {
                              await app.renewItemDate(item, f.key);
                              if (context.mounted) {
                                showMessage(
                                  context,
                                  '${f.label} moved forward by 1 year.',
                                );
                              }
                            }
                          : null,
                    ),
                  for (final c in item.custom)
                    _FieldRow(
                      label: c.label,
                      value: c.value,
                      kind: c.secret ? FieldKind.secret : FieldKind.text,
                    ),
                ],
              ),
            ],
            if (item.reminders.isNotEmpty) ...[
              const SectionHeader('Reminders'),
              InsetGroup(
                dividerIndent: 54,
                children: [
                  for (final r in item.reminders)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          IconBadge(
                            icon: CupertinoIcons.bell_fill,
                            backgroundColor: tf.goldSoft,
                            iconColor: tf.gold,
                            size: 32,
                            iconSize: 15,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _reminderText(item, r),
                              style: TextStyle(
                                color: tf.inkPrimary,
                                fontSize: 14,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            if (item.notes.isNotEmpty) ...[
              const SectionHeader('Notes'),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: tf.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tf.hairline),
                  boxShadow: [
                    BoxShadow(
                      color: tf.shadow,
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: SelectableText(
                  item.notes,
                  style: TextStyle(
                    color: tf.inkPrimary,
                    fontSize: 15.5,
                    height: 1.55,
                  ),
                ),
              ),
            ],
            if (item.attachments.isNotEmpty) ...[
              const SectionHeader('Documents'),
              InsetGroup(
                dividerIndent: 68,
                children: [
                  for (final a in item.attachments)
                    AttachmentTile(attachment: a, grouped: true),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _reminderText(VaultItem item, Reminder r) {
    final label =
        item.template.fields
            .where((f) => f.key == r.field)
            .map((f) => f.label)
            .firstOrNull ??
        r.field;
    final date = parseFieldDate(item.fields[r.field]);
    final days = (r.daysBefore.toList()..sort((a, b) => b.compareTo(a))).join(
      ', ',
    );
    return '$label${date == null ? '' : ' (${formatDate(date)})'}: $days days before';
  }
}

class _FieldRow extends StatefulWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.kind,
    this.fieldKey,
    this.onRenew,
  });

  final String label;
  final String value;
  final FieldKind kind;
  final String? fieldKey;
  final Future<void> Function()? onRenew;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  bool _revealed = false;

  Uri? _actionUri() {
    final trimmed = widget.value.trim();
    if (trimmed.isEmpty) return null;
    if (widget.kind == FieldKind.phone) {
      final cleaned = trimmed.replaceAll(RegExp(r'[^0-9+#*]'), '');
      if (cleaned.isEmpty) return null;
      return Uri(scheme: 'tel', path: cleaned);
    }
    if (widget.kind == FieldKind.url) {
      final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
      final parsed = Uri.tryParse(withScheme);
      if (parsed == null ||
          (parsed.scheme != 'https' && parsed.scheme != 'http') ||
          parsed.host.isEmpty) {
        return null;
      }
      return parsed;
    }
    return null;
  }

  bool get _canOfferRenew {
    if (widget.onRenew == null || widget.kind != FieldKind.date) return false;
    final date = parseFieldDate(widget.value);
    if (date == null) return false;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    return !date.isAfter(start.add(const Duration(days: 45)));
  }

  bool get _useMonospace =>
      (widget.kind == FieldKind.secret && _revealed) ||
      widget.kind == FieldKind.number ||
      widget.kind == FieldKind.phone ||
      (widget.fieldKey != null &&
          (widget.fieldKey!.contains('no') ||
              widget.fieldKey == 'ifsc' ||
              widget.fieldKey == 'number' ||
              widget.fieldKey == 'registration'));

  void _copy(BuildContext context, bool secret) {
    AppScope.read(context).clipboard.copy(widget.value, sensitive: secret);
    showMessage(
      context,
      secret ? 'Copied. The clipboard clears in 30 seconds.' : 'Copied.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final secret = widget.kind == FieldKind.secret;
    final actionUri = _actionUri();
    final shown = switch (widget.kind) {
      FieldKind.secret when !_revealed => '•' * 10,
      FieldKind.date =>
        parseFieldDate(widget.value) == null
            ? widget.value
            : formatDate(parseFieldDate(widget.value)!),
      _ => widget.value,
    };

    return InkWell(
      onTap: () => _copy(context, secret),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.label,
                        style: TextStyle(
                          color: tf.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shown,
                        style: _useMonospace
                            ? monoStyle(
                                context,
                                size: 15.5,
                                color: tf.inkPrimary,
                                weight: FontWeight.w500,
                              )
                            : TextStyle(
                                fontSize: 15.5,
                                color: tf.inkPrimary,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (actionUri != null)
                      _CompactFieldAction(
                        tooltip: widget.kind == FieldKind.phone
                            ? 'Call'
                            : 'Open',
                        icon: widget.kind == FieldKind.phone
                            ? CupertinoIcons.phone_fill
                            : CupertinoIcons.arrow_up_right,
                        accent: true,
                        onPressed: () => openExternalUri(context, actionUri),
                      ),
                    if (secret)
                      _CompactFieldAction(
                        tooltip: _revealed ? 'Hide' : 'Show',
                        icon: _revealed
                            ? CupertinoIcons.eye_slash
                            : CupertinoIcons.eye,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _revealed = !_revealed);
                        },
                      ),
                    _CompactFieldAction(
                      tooltip: 'Copy',
                      icon: CupertinoIcons.doc_on_doc,
                      onPressed: () => _copy(context, secret),
                    ),
                  ],
                ),
              ],
            ),
            if (_canOfferRenew) ...[
              const SizedBox(height: 10),
              ActionChip(
                avatar: Icon(
                  CupertinoIcons.arrow_2_circlepath,
                  size: 16,
                  color: tf.ok,
                ),
                backgroundColor: tf.okSoft,
                side: BorderSide(color: tf.ok.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                label: Text(
                  'Mark renewed (+1 yr)',
                  style: TextStyle(
                    color: tf.ok,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  try {
                    await widget.onRenew!();
                  } on Object catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactFieldAction extends StatelessWidget {
  const _CompactFieldAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.accent = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Material(
          color: accent ? tf.accentSoft : tf.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                icon,
                size: 16,
                color: accent ? tf.accent : tf.inkSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
