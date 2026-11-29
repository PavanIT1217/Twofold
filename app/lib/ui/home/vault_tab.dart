import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/templates.dart';
import '../../services/reminders.dart';
import '../app_scope.dart';
import '../items/item_detail_screen.dart';
import '../items/item_edit_screen.dart';
import '../items/item_tile.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'category_screen.dart';
import 'detail_host.dart';
import '../../data/readiness.dart';

class VaultTab extends StatefulWidget {
  const VaultTab({super.key});

  @override
  State<VaultTab> createState() => _VaultTabState();
}

class _VaultTabState extends State<VaultTab> {
  final _search = TextEditingController();
  String _query = '';
  bool _showingUpcomingSheet = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Opened from a renewal notification: show what's coming up.
  void _maybeShowUpcoming(List<Upcoming> upcoming) {
    final app = AppScope.read(context);
    if (!app.pendingShowUpcoming || _showingUpcomingSheet) return;
    _showingUpcomingSheet = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      app.clearPendingShowUpcoming();
      try {
        await showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          showDragHandle: true,
          useSafeArea: true,
          builder: (context) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Text('Coming up', style: context.type.title1),
              ),
              if (upcoming.isEmpty)
                const EmptyState(
                  icon: CupertinoIcons.calendar,
                  title: 'Nothing due soon',
                  message: 'Nothing is due in the next 45 days.',
                )
              else
                TfSection(
                  topGap: 12,
                  children: [
                    for (final u in upcoming) UpcomingRow(upcoming: u),
                  ],
                ),
            ],
          ),
        );
      } finally {
        _showingUpcomingSheet = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final vault = app.vault;
    if (vault == null) return const SizedBox.shrink();
    final items = vault.items;
    final canEdit = vault.myRole.canEdit;
    final query = _query.trim().toLowerCase();
    final results = query.isEmpty
        ? const <VaultItem>[]
        : items.where((i) => i.searchText.contains(query)).toList();
    final pinned = items
        .where((i) => i.pinned || i.type == 'read_first')
        .toList();
    final upcoming = upcomingDates(items, DateTime.now());
    _maybeShowUpcoming(upcoming);
    final counts = <Category, int>{};
    for (final i in items) {
      counts.update(i.template.category, (n) => n + 1, ifAbsent: () => 1);
    }
    final readiness = readinessOf(items);

    final statusText = app.syncing
        ? 'Syncing with your family…'
        : app.lastSyncAt != null
        ? 'Encrypted · Synced ${timeAgo(app.lastSyncAt!)}'
        : app.nearby.isNotEmpty
        ? 'Encrypted · ${app.nearby.length} family phone nearby'
        : 'Encrypted on this phone';

    return TfPage(
      title: vault.roster.vaultName,
      isTabRoot: true,
      bottomPadding: 110,
      onRefresh: app.syncing ? null : app.syncNow,
      actions: [
        TfNavButton(
          icon: CupertinoIcons.lock_fill,
          label: 'Lock',
          onPressed: app.lock,
        ),
        if (canEdit)
          TfNavButton(
            icon: CupertinoIcons.add,
            label: 'Add',
            prominent: true,
            onPressed: () => addItem(context),
          ),
      ],
      slivers: [
        SliverResponsive(
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Row(
                  children: [
                    app.syncing
                        ? const CupertinoActivityIndicator(radius: 6)
                        : Icon(
                            CupertinoIcons.lock_fill,
                            size: 12,
                            color: tf.ok,
                          ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        statusText,
                        style: context.type.footnoteSecondary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CupertinoSearchTextField(
                  controller: _search,
                  placeholder: 'Search the vault',
                  backgroundColor: tf.inkPrimary.withValues(
                    alpha: context.isDark ? 0.12 : 0.06,
                  ),
                  style: context.type.body,
                  onChanged: (v) => setState(() => _query = v),
                  onSuffixTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _search.clear();
                      _query = '';
                    });
                  },
                ),
              ),
              if (app.corruptedRecordCount > 0)
                _DamagedBanner(count: app.corruptedRecordCount),
              if (query.isNotEmpty)
                results.isEmpty
                    ? const EmptyState(
                        icon: CupertinoIcons.search,
                        title: 'Nothing matches.',
                        message:
                            'Search looks at titles, notes and details, '
                            'never passwords.',
                      )
                    : TfSection(
                        header:
                            '${results.length} '
                            '${results.length == 1 ? 'result' : 'results'}',
                        children: [
                          for (final item in results) ItemTile(item: item),
                        ],
                      )
              else if (items.isEmpty)
                _EmptyVault(canEdit: canEdit)
              else ...[
                if (canEdit || !readiness.complete)
                  _ReadinessCard(readiness: readiness, canEdit: canEdit),
                for (final item in pinned)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _PinnedCard(item: item),
                  ),
                if (upcoming.isNotEmpty)
                  TfSection(
                    header: 'Coming up',
                    children: [
                      for (final u in upcoming.take(4))
                        UpcomingRow(upcoming: u),
                    ],
                  ),
                _CategoryGrid(counts: counts, total: items.length),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DamagedBanner extends StatelessWidget {
  const _DamagedBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: TfCard(
        color: tf.dangerSoft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: tf.danger,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count damaged '
                    '${count == 1 ? 'record was' : 'records were'} skipped',
                    style: context.type.headline.copyWith(color: tf.danger),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Sync with a paired phone or restore a backup to get '
                    '${count == 1 ? 'it' : 'them'} back.',
                    style: context.type.subhead,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How much of what a family needs is written down, as a ring.
class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.readiness, required this.canEdit});

  final Readiness readiness;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final next = readiness.next;
    final ringColor = readiness.complete ? tf.ok : tf.gold;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Semantics(
        label:
            'Family readiness: ${readiness.done.length} of '
            '${readiness.total} essentials',
        button: true,
        excludeSemantics: true,
        child: TfCard(
          onTap: () => _showChecklist(context),
          child: Row(
            children: [
              ProgressRing(
                fraction: readiness.fraction,
                color: ringColor,
                size: 58,
                child: readiness.complete
                    ? Icon(CupertinoIcons.checkmark_alt, color: tf.ok, size: 26)
                    : Text(
                        '${readiness.done.length}/${readiness.total}',
                        style: context.type.subhead.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabular,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      readiness.complete
                          ? 'Your family is ready'
                          : 'Family readiness',
                      style: context.type.headline,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      readiness.complete
                          ? 'Everything they\'d look for first is here.'
                          : next == null || !canEdit
                          ? '${readiness.missing.length} essentials still missing'
                          : 'Next: ${next.title.replaceFirst(RegExp('^(Add|Write|Save) '), '')}',
                      style: context.type.subheadSecondary,
                    ),
                  ],
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 17,
                color: tf.inkTertiary.withValues(alpha: 0.75),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChecklist(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.94,
        builder: (sheet, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text('Family readiness', style: sheet.type.title1),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Text(
                'The records a family looks for first when something '
                'happens. Add them once; Twofold keeps every paired phone '
                'up to date.',
                style: sheet.type.subheadSecondary,
              ),
            ),
            TfSection(
              children: [
                for (final e in essentials)
                  Builder(
                    builder: (context) {
                      final done = readiness.done.contains(e);
                      return TfRow(
                        leading: Icon(
                          done
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.circle,
                          size: 26,
                          color: done ? context.tf.ok : context.tf.inkTertiary,
                        ),
                        title: e.title,
                        subtitle: e.why,
                        accessory: done || !canEdit
                            ? TfAccessory.none
                            : TfAccessory.chevron,
                        onTap: done || !canEdit
                            ? null
                            : () {
                                Navigator.pop(sheet);
                                addItem(context, type: e.type);
                              },
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A circular progress ring, like the Activity rings.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.fraction,
    required this.color,
    this.size = 56,
    this.stroke = 7,
    this.child,
  });

  final double fraction;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraction),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(value, color, stroke),
        child: Center(child: child),
      ),
      child: child,
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.stroke);

  final double value;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = color.withValues(alpha: 0.18);
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color;
}

class _EmptyVault extends StatelessWidget {
  const _EmptyVault({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 36, 28, 0),
          child: Column(
            children: [
              const TwofoldEmblem(size: 64),
              const SizedBox(height: 18),
              Text(
                'Your vault is empty',
                textAlign: TextAlign.center,
                style: displaySerif(context, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                canEdit
                    ? 'Start with what your family would look for first. '
                          'Everything stays encrypted on this phone.'
                    : 'What your family adds appears here after the next '
                          'sync on your home Wi-Fi.',
                textAlign: TextAlign.center,
                style: context.type.subheadSecondary,
              ),
            ],
          ),
        ),
        if (canEdit)
          TfSection(
            header: 'Start with these',
            children: [
              for (final e in essentials.take(4))
                TfRow(
                  leading: TemplateBadge(template: templateFor(e.type)),
                  title: e.title,
                  subtitle: e.why,
                  onTap: () => addItem(context, type: e.type),
                ),
            ],
          ),
      ],
    );
  }
}

/// A pinned item, shown as a card at the top ("Read this first").
class _PinnedCard extends StatelessWidget {
  const _PinnedCard({required this.item});

  final VaultItem item;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final emergency = item.type == 'read_first';
    final preview = item.notes.isNotEmpty
        ? item.notes
        : item.whatToDo.isNotEmpty
        ? item.whatToDo
        : itemSummary(item) ?? item.template.label;
    return Semantics(
      button: true,
      child: PressScale(
        haptic: true,
        onTap: () => openItem(context, item),
        onLongPress: () => showItemActions(context, item),
        child: Container(
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tf.heroStart, tf.heroEnd],
            ),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                top: 0,
                right: 0,
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(22),
                  ),
                  child: FoldedCornerAccent(size: 26, color: Brand.gold),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 34, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          emergency
                              ? CupertinoIcons.book_fill
                              : CupertinoIcons.pin_fill,
                          size: 13,
                          color: tf.heroAccent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          emergency ? 'In an emergency' : 'Pinned',
                          style: context.type.footnote.copyWith(
                            color: tf.heroAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title.isEmpty ? item.template.label : item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.title3.copyWith(color: tf.heroFg),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.subhead.copyWith(color: tf.heroMuted),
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

/// A renewal or due date, with a calendar-page date tile.
class UpcomingRow extends StatelessWidget {
  const UpcomingRow({super.key, required this.upcoming});

  final Upcoming upcoming;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final days = upcoming.daysFrom(DateTime.now());
    final when = switch (days) {
      < 0 => '${-days} days ago',
      0 => 'today',
      1 => 'tomorrow',
      _ => 'in $days days',
    };
    final urgent = days <= 7;
    final item = upcoming.item;
    return TfRow(
      leading: CalendarTile(date: upcoming.date, urgent: urgent),
      title: item.title.isEmpty ? item.template.label : item.title,
      subtitle: '${upcoming.fieldLabel} $when',
      subtitleColor: urgent ? tf.danger : null,
      maxSubtitleLines: 1,
      onTap: () => openItem(context, item),
      onLongPress: () => showItemActions(context, item),
    );
  }
}

/// A small calendar page: month above, day below.
class CalendarTile extends StatelessWidget {
  const CalendarTile({super.key, required this.date, this.urgent = false});

  final DateTime date;
  final bool urgent;

  static const _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', //
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return ExcludeSemantics(
      child: Container(
        width: 40,
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: ShapeDecoration(
          color: urgent ? tf.dangerSoft : tf.inkPrimary.withValues(alpha: 0.06),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _months[date.month - 1],
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: urgent ? tf.danger : TfTint.red(context),
              ),
            ),
            Text(
              '${date.day}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 19,
                height: 1.1,
                fontWeight: FontWeight.w600,
                color: tf.inkPrimary,
                fontFeatures: tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Categories as tiles with counts, like Reminders' smart lists.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.counts, required this.total});

  final Map<Category, int> counts;
  final int total;

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final c in Category.values)
        if ((counts[c] ?? 0) > 0) c,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Categories'),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 560 ? 3 : 2;
              const gap = 12.0;
              final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: w,
                    child: _CategoryTile(
                      label: 'All items',
                      icon: CupertinoIcons.tray_full_fill,
                      color: TfTint.graphite(context),
                      count: total,
                      onTap: () => Navigator.push(
                        context,
                        appRoute<void>(const CategoryScreen()),
                      ),
                    ),
                  ),
                  for (final c in visible)
                    SizedBox(
                      width: w,
                      child: _CategoryTile(
                        label: c.label,
                        icon: c.icon,
                        color: c.tint(context),
                        count: counts[c]!,
                        onTap: () => Navigator.push(
                          context,
                          appRoute<void>(CategoryScreen(category: c)),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label, $count ${count == 1 ? 'item' : 'items'}',
    button: true,
    excludeSemantics: true,
    child: TfCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: Colors.white),
              ),
              const Spacer(),
              Text(
                '$count',
                style: context.type.title1.copyWith(fontFeatures: tabular),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.headline.copyWith(
              color: context.tf.inkSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

ItemTemplate templateFor(String type) =>
    templates.firstWhere((t) => t.type == type);

void openItem(BuildContext context, VaultItem item) {
  final pane = DetailHost.maybeOf(context);
  if (pane != null) {
    pane.value = item.id;
    return;
  }
  Navigator.push(context, appRoute<void>(ItemDetailScreen(itemId: item.id)));
}

/// Picks a template (unless [type] is given) and opens the editor.
Future<void> addItem(BuildContext context, {String? type}) async {
  final chosen = type ?? await pickTemplate(context);
  if (chosen == null || !context.mounted) return;
  final draft = AppScope.read(context).vault!.draft(chosen);
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push(appRoute<void>(ItemEditScreen(item: draft, isNew: true), modal: true));
}

/// The "what are you adding?" sheet.
Future<String?> pickTemplate(
  BuildContext context, {
  Category? initialCategory,
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) {
    final categories = initialCategory == null
        ? Category.values
        : [initialCategory];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: initialCategory == null ? 0.86 : 0.55,
      maxChildSize: 0.94,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Text('What are you adding?', style: context.type.title1),
          ),
          for (final c in categories)
            TfSection(
              header: c.label,
              topGap: 20,
              children: [
                for (final t in templates.where((t) => t.category == c))
                  TfRow(
                    leading: TemplateBadge(template: t),
                    title: t.label,
                    subtitle: t.titleHint.isEmpty ? null : t.titleHint,
                    onTap: () => Navigator.pop(context, t.type),
                  ),
              ],
            ),
        ],
      ),
    );
  },
);
