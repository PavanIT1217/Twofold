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
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Text('Coming up', style: displaySerif(context, size: 26)),
                const SizedBox(height: 14),
                if (upcoming.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Nothing is due in the next 45 days.',
                      style: TextStyle(color: context.tf.inkSecondary),
                    ),
                  )
                else
                  InsetGroup(
                    dividerIndent: 68,
                    children: [
                      for (final u in upcoming) _UpcomingRow(upcoming: u),
                    ],
                  ),
              ],
            ),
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
    final readFirst = items
        .where((i) => i.type == 'read_first' || i.pinned)
        .toList();
    final upcoming = upcomingDates(items, DateTime.now());
    _maybeShowUpcoming(upcoming);
    final counts = <Category, int>{};
    for (final i in items) {
      counts.update(i.template.category, (n) => n + 1, ifAbsent: () => 1);
    }

    final statusText = app.syncing
        ? 'Syncing with family…'
        : app.lastSyncAt != null
        ? 'Encrypted · Synced ${timeAgo(app.lastSyncAt!)}'
        : app.nearby.isNotEmpty
        ? 'Encrypted · ${app.nearby.length} nearby on Wi-Fi'
        : 'Encrypted on this device';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vault.roster.vaultName,
                              style: displaySerif(context, size: 30),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: app.syncing ? tf.gold : tf.ok,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    statusText,
                                    style: TextStyle(
                                      color: tf.inkSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleActionButton(
                            tooltip: 'Sync with family phones',
                            icon: CupertinoIcons.arrow_2_circlepath,
                            busy: app.syncing,
                            onPressed: app.syncing ? null : app.syncNow,
                          ),
                          const SizedBox(width: 8),
                          CircleActionButton(
                            tooltip: 'Lock',
                            icon: CupertinoIcons.lock_fill,
                            onPressed: app.lock,
                          ),
                          if (canEdit) ...[
                            const SizedBox(width: 8),
                            HeaderPillButton(
                              icon: Icons.add_rounded,
                              label: 'Add',
                              onPressed: () => addItem(context),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 112),
                sliver: SliverList.list(
                  children: [
                    SearchBar(
                      controller: _search,
                      hintText: 'Search the vault',
                      leading: Icon(
                        CupertinoIcons.search,
                        size: 18,
                        color: tf.inkSecondary,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                      trailing: [
                        if (_query.isNotEmpty)
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              size: 18,
                              color: tf.inkSecondary,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _search.clear();
                                _query = '';
                              });
                            },
                          ),
                      ],
                    ),
                    if (app.corruptedRecordCount > 0) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: tf.dangerSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: tf.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle_fill,
                              color: tf.danger,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${app.corruptedRecordCount} damaged '
                                    '${app.corruptedRecordCount == 1 ? 'record was' : 'records were'} skipped',
                                    style: TextStyle(
                                      color: tf.danger,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Sync with a paired phone or restore from backup to recover.',
                                    style: TextStyle(
                                      color: tf.inkPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (query.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      if (results.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(
                                CupertinoIcons.search,
                                size: 32,
                                color: tf.inkTertiary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Nothing matches.',
                                style: TextStyle(
                                  color: tf.inkSecondary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        InsetGroup(
                          dividerIndent: 68,
                          children: [
                            for (final item in results)
                              ItemTile(item: item, grouped: true),
                          ],
                        ),
                    ] else if (items.isEmpty) ...[
                      _EmptyVault(canEdit: canEdit),
                    ] else ...[
                      if (readFirst.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        if (readFirst.length == 1)
                          _PinnedCard(item: readFirst.first)
                        else
                          SizedBox(
                            height: 112,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: readFirst.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, i) => SizedBox(
                                width: 290,
                                child: _PinnedCard(item: readFirst[i]),
                              ),
                            ),
                          ),
                      ],
                      if (upcoming.isNotEmpty) ...[
                        SectionHeader(
                          'Coming up',
                          trailing: Text(
                            '${upcoming.length} due soon',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tf.gold,
                            ),
                          ),
                        ),
                        InsetGroup(
                          dividerIndent: 68,
                          children: [
                            for (final u in upcoming.take(5))
                              _UpcomingRow(upcoming: u),
                          ],
                        ),
                      ],
                      SectionHeader(
                        'Categories',
                        trailing: Text(
                          '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                          style: monoStyle(
                            context,
                            size: 12,
                            color: tf.inkTertiary,
                          ),
                        ),
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = constraints.maxWidth >= 540 ? 3 : 2;
                          const gap = 10.0;
                          final tileWidth =
                              (constraints.maxWidth - gap * (cols - 1)) / cols;
                          final visibleCategories = [
                            for (final c in Category.values)
                              if ((counts[c] ?? 0) > 0) c,
                          ];
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              for (final c in visibleCategories)
                                SizedBox(
                                  width: tileWidth,
                                  child: _CategoryCard(
                                    category: c,
                                    count: counts[c]!,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SectionHeader('Recently changed'),
                      InsetGroup(
                        dividerIndent: 68,
                        children: [
                          for (final item in items.take(6))
                            ItemTile(item: item, grouped: true),
                        ],
                      ),
                    ],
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

class _EmptyVault extends StatelessWidget {
  const _EmptyVault({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          const TwofoldEmblem(size: 62),
          const SizedBox(height: 16),
          Text('Your vault is empty', style: displaySerif(context, size: 28)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              canEdit
                  ? 'Start with the essentials your family would look for first. Everything stays encrypted on this phone.'
                  : 'Items your family adds will appear here after the next Wi-Fi sync.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tf.inkSecondary,
                fontSize: 14.5,
                height: 1.48,
              ),
            ),
          ),
          if (canEdit) ...[
            const SizedBox(height: 24),
            InsetGroup(
              dividerIndent: 66,
              children: [
                _StarterRow(
                  category: Category.notes,
                  title: 'Write "Read this first"',
                  subtitle: 'Who to call & where the originals are kept',
                  onTap: () => addItem(context, type: 'read_first'),
                ),
                _StarterRow(
                  category: Category.insurance,
                  title: 'Add health or life insurance',
                  subtitle: 'Policy number, helpline & cashless e-card',
                  onTap: () => addItem(context, type: 'health_insurance'),
                ),
                _StarterRow(
                  category: Category.banking,
                  title: 'Add primary bank account',
                  subtitle: 'Account number, nominee & branch details',
                  onTap: () => addItem(context, type: 'bank_account'),
                ),
                _StarterRow(
                  category: Category.passwords,
                  title: 'Save a shared login',
                  subtitle: 'With built-in strong password generator',
                  onTap: () => addItem(context, type: 'login'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StarterRow extends StatelessWidget {
  const _StarterRow({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Category category;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            CategoryBadge(category: category, size: 38, iconSize: 18),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: tf.inkSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 16, color: tf.inkTertiary),
          ],
        ),
      ),
    );
  }
}

class _PinnedCard extends StatelessWidget {
  const _PinnedCard({required this.item});

  final VaultItem item;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return PressScale(
      haptic: true,
      onTap: () => openItem(context, item),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tf.heroStart, tf.heroEnd],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: context.isDark ? 0.35 : 0.16,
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
                child: FoldedCornerAccent(size: 26, color: Brand.gold),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 26, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.pin_fill,
                          size: 12,
                          color: tf.heroAccent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.type == 'read_first'
                              ? 'PINNED · EMERGENCY'
                              : 'PINNED',
                          style: TextStyle(
                            color: tf.heroAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title.isEmpty ? 'Read this first' : item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: displaySerif(context, size: 21, color: tf.heroFg),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.notes.isNotEmpty
                          ? item.notes
                          : item.whatToDo.isNotEmpty
                          ? item.whatToDo
                          : 'Tap to open',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: tf.heroMuted, fontSize: 13.5),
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

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.upcoming});

  final Upcoming upcoming;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final days = upcoming.daysFrom(DateTime.now());
    final when = switch (days) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'in $days days',
    };
    final badgeBg = days <= 7
        ? tf.dangerSoft
        : days <= 21
        ? tf.goldSoft
        : tf.surfaceSubtle;
    final badgeFg = days <= 7
        ? tf.danger
        : days <= 21
        ? tf.gold
        : tf.inkPrimary;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        openItem(context, upcoming.item);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Text(
                days == 0 ? 'NOW' : '${days}d',
                style: monoStyle(
                  context,
                  size: days == 0 ? 11 : 13.5,
                  color: badgeFg,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    upcoming.item.title.isEmpty
                        ? upcoming.item.template.label
                        : upcoming.item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${upcoming.fieldLabel} $when · ${formatDate(upcoming.date)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: tf.inkSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 16, color: tf.inkTertiary),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.count});

  final Category category;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return PressScale(
      haptic: true,
      onTap: () => Navigator.push(
        context,
        appRoute<void>(CategoryScreen(category: category)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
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
        child: Row(
          children: [
            CategoryBadge(category: category, size: 38, iconSize: 18),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: -0.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count ${count == 1 ? 'item' : 'items'}',
                    style: monoStyle(context, size: 12, color: tf.inkSecondary),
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

void openItem(BuildContext context, VaultItem item) =>
    Navigator.push(context, appRoute<void>(ItemDetailScreen(itemId: item.id)));

/// Picks a template (unless [type] is given) and opens the editor.
Future<void> addItem(BuildContext context, {String? type}) async {
  final chosen = type ?? await pickTemplate(context);
  if (chosen == null || !context.mounted) return;
  final draft = AppScope.read(context).vault!.draft(chosen);
  await Navigator.push(
    context,
    appRoute<void>(ItemEditScreen(item: draft, isNew: true)),
  );
}

Future<String?> pickTemplate(
  BuildContext context, {
  Category? initialCategory,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final tf = context.tf;
    final categories = initialCategory == null
        ? Category.values
        : [initialCategory];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: initialCategory == null ? 0.8 : 0.55,
      maxChildSize: 0.92,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text('What are you adding?', style: displaySerif(context, size: 26)),
          const SizedBox(height: 4),
          Text(
            'Choose a template tailored for family records.',
            style: TextStyle(color: tf.inkSecondary, fontSize: 14),
          ),
          for (final c in categories) ...[
            SectionHeader(c.label),
            InsetGroup(
              dividerIndent: 62,
              children: [
                for (final t in templates.where((t) => t.category == c))
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, t.type);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          CategoryBadge(category: c, size: 34, iconSize: 16),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.label,
                                  style: TextStyle(
                                    color: tf.inkPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (t.titleHint.isNotEmpty) ...[
                                  const SizedBox(height: 1),
                                  Text(
                                    t.titleHint,
                                    style: TextStyle(
                                      color: tf.inkSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 16,
                            color: tf.inkTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  },
);
