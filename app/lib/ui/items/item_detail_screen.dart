import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/templates.dart';
import '../../services/reminders.dart';
import '../app_scope.dart';
import '../home/detail_host.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'attachment_view.dart';
import 'item_edit_screen.dart';

/// Fields worth showing large on an item's card.
const _idKeys = [
  'policy_no',
  'account_no',
  'locker_no',
  'deposit_no',
  'number',
  'registration_no',
  'vehicle',
  'username',
  'phone',
];

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final item = app.vault?.item(itemId);
    if (item == null || item.deleted) {
      return const TfPage(
        title: '',
        largeTitle: false,
        slivers: [
          SliverToBoxAdapter(
            child: EmptyState(
              icon: CupertinoIcons.trash,
              title: 'This item was removed.',
            ),
          ),
        ],
      );
    }
    final template = item.template;
    final canEdit = app.vault!.myRole.canEdit;
    final author = app.vault!.roster.members[item.updatedBy]?.name ?? 'someone';

    final populated = [
      for (final f in template.fields)
        if ((item.fields[f.key] ?? '').isNotEmpty) f,
    ];

    Future<void> trash() async {
      final ok = await confirm(
        context,
        title: 'Move to trash?',
        message:
            'It stays in the trash for 30 days on every family phone, then '
            'it\'s deleted.',
        action: 'Move to trash',
        destructive: true,
      );
      if (ok && context.mounted) {
        await app.trashItem(item.id);
        if (!context.mounted) return;
        final pane = DetailHost.maybeOf(context);
        if (pane != null) {
          pane.value = null;
        } else {
          Navigator.pop(context);
        }
      }
    }

    return TfPage(
      // The card already shows the title large.
      title: '',
      largeTitle: false,
      previousPageTitle: 'Back',
      actions: [
        if (canEdit) ...[
          TfNavTextButton(
            label: 'Edit',
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              appRoute<void>(
                ItemEditScreen(item: item, isNew: false),
                modal: true,
              ),
            ),
          ),
          TfMenuButton(
            actions: [
              TfMenuAction(
                label: item.pinned ? 'Unpin' : 'Pin to the top',
                icon: item.pinned
                    ? CupertinoIcons.pin_slash
                    : CupertinoIcons.pin,
                onPressed: () =>
                    app.saveItem(item.copyWith(pinned: !item.pinned)),
              ),
              TfMenuAction(
                label: 'Move to trash',
                icon: CupertinoIcons.trash,
                destructive: true,
                onPressed: trash,
              ),
            ],
          ),
        ],
      ],
      slivers: [
        SliverResponsive(
          maxWidth: 640,
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _PassCard(item: item),
              ),
              _QuickActions(item: item, fields: populated),
              if (item.whatToDo.isNotEmpty) _WhatToDo(text: item.whatToDo),
              if (populated.isNotEmpty || item.custom.isNotEmpty)
                TfSection(
                  header: 'Details',
                  footer: 'Tap a detail to copy it.',
                  dividerInset: 16,
                  children: [
                    for (final f in populated)
                      _FieldRow(
                        label: f.label,
                        value: item.fields[f.key]!,
                        kind: f.kind,
                        onRenew: canEdit && f.kind == FieldKind.date
                            ? () async {
                                await app.renewItemDate(item, f.key);
                                if (context.mounted) {
                                  showMessage(
                                    context,
                                    '${f.label} moved forward by a year',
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
              if (item.notes.isNotEmpty)
                TfSection(
                  header: item.type == 'read_first' ? 'Note' : 'Notes',
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: SelectableText(
                        item.notes,
                        style: context.type.body.copyWith(height: 1.45),
                      ),
                    ),
                  ],
                ),
              if (item.attachments.isNotEmpty)
                TfSection(
                  header: 'Documents',
                  children: [
                    for (final a in item.attachments)
                      AttachmentTile(attachment: a),
                  ],
                ),
              if (item.reminders.isNotEmpty)
                TfSection(
                  header: 'Reminders',
                  children: [
                    for (final r in item.reminders)
                      TfRow(
                        leading: TfIconTile(
                          icon: CupertinoIcons.bell_fill,
                          color: TfTint.red(context),
                        ),
                        title: _reminderText(item, r),
                        accessory: TfAccessory.none,
                      ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 22, 32, 0),
                child: Text(
                  'Updated ${timeAgo(item.updatedAt)} by $author',
                  textAlign: TextAlign.center,
                  style: context.type.footnoteSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _reminderText(VaultItem item, Reminder r) {
    final label =
        item.template.fields
            .where((f) => f.key == r.field)
            .map((f) => f.label)
            .firstOrNull ??
        r.field;
    final days = (r.daysBefore.toList()..sort((a, b) => b.compareTo(a))).join(
      ', ',
    );
    return '$label: $days days before';
  }
}

/// The item as a card, like a pass in Apple Wallet: type, title and the
/// one or two details people look for first.
class _PassCard extends StatelessWidget {
  const _PassCard({required this.item});

  final VaultItem item;

  @override
  Widget build(BuildContext context) {
    final template = item.template;
    final tint = template.category.tint(context);
    final hsl = HSLColor.fromColor(tint);
    final top = hsl
        .withLightness((hsl.lightness * 0.92).clamp(0.0, 1.0))
        .toColor();
    final bottom = hsl
        .withLightness((hsl.lightness * 0.62).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation * 0.9).clamp(0.0, 1.0))
        .toColor();

    FieldSpec? idField;
    for (final k in _idKeys) {
      final f = template.fields.where((f) => f.key == k).firstOrNull;
      if (f != null && (item.fields[k] ?? '').isNotEmpty) {
        idField = f;
        break;
      }
    }
    final dateField = template.dateFields
        .where((f) => parseFieldDate(item.fields[f.key]) != null)
        .firstOrNull;
    final date = dateField == null
        ? null
        : parseFieldDate(item.fields[dateField.key]);
    final now = DateTime.now();
    final days = date == null
        ? null
        : DateTime(
            date.year,
            date.month,
            date.day,
          ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final hidden = idField?.kind == FieldKind.secret;

    return Container(
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        shadows: [
          BoxShadow(
            color: bottom.withValues(alpha: context.isDark ? 0.4 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: ShapeDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(template.icon, size: 17, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  template.label,
                  style: context.type.subhead.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (item.pinned)
                const Icon(
                  CupertinoIcons.pin_fill,
                  size: 15,
                  color: Colors.white,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            item.title.isEmpty ? template.label : item.title,
            style: context.type.title1.copyWith(color: Colors.white),
          ),
          if (idField != null || date != null) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 28,
              runSpacing: 12,
              children: [
                if (idField != null)
                  _PassField(
                    label: idField.label,
                    value: hidden ? '••••••••' : item.fields[idField.key]!,
                  ),
                if (date != null)
                  _PassField(
                    label: dateField!.label,
                    value: formatDate(date),
                    note: days == null
                        ? null
                        : days < 0
                        ? '${-days} days ago'
                        : days == 0
                        ? 'Today'
                        : days <= 60
                        ? 'In $days days'
                        : null,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PassField extends StatelessWidget {
  const _PassField({required this.label, required this.value, this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label.toUpperCase(),
        style: context.type.caption.copyWith(
          color: Colors.white.withValues(alpha: 0.78),
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
      const SizedBox(height: 2),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(
            value,
            style: context.type.headline.copyWith(
              color: Colors.white,
              fontFeatures: tabular,
            ),
          ),
          if (note != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                note!,
                style: context.type.caption.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

/// Call, open and copy, as large buttons under the card (like Contacts).
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.item, required this.fields});

  final VaultItem item;
  final List<FieldSpec> fields;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final phone = fields.where((f) => f.kind == FieldKind.phone).firstOrNull;
    final url = fields.where((f) => f.kind == FieldKind.url).firstOrNull;
    final secret = fields.where((f) => f.kind == FieldKind.secret).firstOrNull;
    final tel = phone == null ? null : _telUri(item.fields[phone.key]!);
    final web = url == null ? null : _webUri(item.fields[url.key]!);
    final actions = <Widget>[
      if (tel != null)
        _ActionButton(
          icon: CupertinoIcons.phone_fill,
          label: 'Call',
          detail: phone!.label,
          onTap: () => openExternalUri(context, tel),
        ),
      if (web != null)
        _ActionButton(
          icon: CupertinoIcons.compass_fill,
          label: 'Open',
          detail: web.host,
          onTap: () => openExternalUri(context, web),
        ),
      if (secret != null)
        _ActionButton(
          icon: CupertinoIcons.doc_on_doc_fill,
          label: 'Copy ${secret.label.toLowerCase()}',
          detail: secret.label,
          onTap: () async {
            await app.clipboard.copy(item.fields[secret.key]!, sensitive: true);
            if (context.mounted) {
              showMessage(
                context,
                'Copied. The clipboard clears in 30 seconds.',
              );
            }
          },
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          for (final (i, a) in actions.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: a),
          ],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.manual,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        hint: detail,
        excludeSemantics: true,
        child: TfCard(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Column(
            children: [
              Icon(icon, size: 22, color: tf.accent),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.footnote.copyWith(
                  color: tf.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WhatToDo extends StatelessWidget {
  const _WhatToDo({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: TfCard(
        color: tf.goldSoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(CupertinoIcons.lightbulb_fill, size: 17, color: tf.gold),
                const SizedBox(width: 6),
                Text(
                  'What to do',
                  style: context.type.headline.copyWith(color: tf.gold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              text,
              style: context.type.body.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

Uri? _telUri(String value) {
  final cleaned = value.trim().replaceAll(RegExp(r'[^0-9+#*]'), '');
  return cleaned.isEmpty ? null : Uri(scheme: 'tel', path: cleaned);
}

Uri? _webUri(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final parsed = Uri.tryParse(
    trimmed.contains('://') ? trimmed : 'https://$trimmed',
  );
  if (parsed == null ||
      (parsed.scheme != 'https' && parsed.scheme != 'http') ||
      parsed.host.isEmpty) {
    return null;
  }
  return parsed;
}

/// A detail: label above value. Tap to copy; secrets can be revealed.
class _FieldRow extends StatefulWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.kind,
    this.onRenew,
  });

  final String label;
  final String value;
  final FieldKind kind;
  final Future<void> Function()? onRenew;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  bool _revealed = false;

  bool get _canOfferRenew {
    if (widget.onRenew == null || widget.kind != FieldKind.date) return false;
    final date = parseFieldDate(widget.value);
    if (date == null) return false;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    return !date.isAfter(start.add(const Duration(days: 45)));
  }

  void _copy() {
    final secret = widget.kind == FieldKind.secret;
    AppScope.read(context).clipboard.copy(widget.value, sensitive: secret);
    showMessage(
      context,
      secret
          ? 'Copied. The clipboard clears in 30 seconds.'
          : 'Copied ${widget.label.toLowerCase()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final secret = widget.kind == FieldKind.secret;
    final date = widget.kind == FieldKind.date
        ? parseFieldDate(widget.value)
        : null;
    final shown = secret && !_revealed
        ? '•' * 10
        : date != null
        ? formatDate(date)
        : widget.value;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        _copy();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    label:
                        '${widget.label}: '
                        '${secret && !_revealed ? 'hidden' : shown}',
                    hint: 'Double-tap to copy',
                    button: true,
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: context.type.footnoteSecondary,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          shown,
                          style: secret && _revealed
                              ? monoStyle(context, size: 17, letterSpacing: 0.4)
                              : context.type.body.copyWith(
                                  fontFeatures: tabular,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (secret)
                  Tooltip(
                    message: _revealed ? 'Hide' : 'Show',
                    triggerMode: TooltipTriggerMode.manual,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 44),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _revealed = !_revealed);
                      },
                      child: Icon(
                        _revealed
                            ? CupertinoIcons.eye_slash
                            : CupertinoIcons.eye,
                        size: 21,
                        color: tf.accent,
                      ),
                    ),
                  ),
              ],
            ),
            if (_canOfferRenew) ...[
              const SizedBox(height: 8),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                color: tf.okSoft,
                borderRadius: BorderRadius.circular(999),
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  try {
                    await widget.onRenew!();
                  } on Object catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.arrow_clockwise,
                      size: 15,
                      color: tf.ok,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mark renewed (+1 yr)',
                      style: context.type.subhead.copyWith(
                        color: tf.ok,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
