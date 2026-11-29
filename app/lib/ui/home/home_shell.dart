import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../family/family_tab.dart';
import '../settings/settings_tab.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/ios_primitives.dart';
import 'vault_tab.dart';
import 'detail_host.dart';
import '../items/item_detail_screen.dart';

/// The unlocked app: Vault, Family and Settings tabs with a floating frosted
/// glass tab bar on phones and an adaptive sidebar on tablets.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

typedef _TabDef = ({IconData icon, IconData selectedIcon, String label});

const List<_TabDef> _tabs = [
  (
    icon: CupertinoIcons.lock_shield,
    selectedIcon: CupertinoIcons.lock_shield_fill,
    label: 'Vault',
  ),
  (
    icon: CupertinoIcons.person_2,
    selectedIcon: CupertinoIcons.person_2_fill,
    label: 'Family',
  ),
  (
    icon: CupertinoIcons.gear,
    selectedIcon: CupertinoIcons.gear_solid,
    label: 'Settings',
  ),
];

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _selected = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_tab == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hasNearby = app.nearby.isNotEmpty;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 768;

    const pages = [VaultTab(), FamilyTab(), SettingsTab()];

    if (wide) {
      final tf = context.tf;
      final split = width >= 1000;
      final app = AppScope.of(context);
      return Scaffold(
        backgroundColor: tf.canvas,
        body: Row(
          children: [
            SizedBox(
              width: 250,
              child: SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 18, 10, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            const TwofoldEmblem(size: 32, elevated: false),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                app.vault?.roster.vaultName ?? 'Twofold',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.headline,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final (i, t) in _tabs.indexed) ...[
                        _SidebarItem(
                          icon: t.icon,
                          selectedIcon: t.selectedIcon,
                          label: t.label,
                          selected: _tab == i,
                          badge: i == 1 && hasNearby,
                          onTap: () => _select(i),
                        ),
                        const SizedBox(height: 2),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(24),
                ),
                child: IndexedStack(
                  index: _tab,
                  children: [
                    split ? _VaultSplit(selected: _selected) : const VaultTab(),
                    pages[1],
                    pages[2],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final tf = context.tf;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: DecoratedBox(
        // Content fades out under the bar instead of showing through it.
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tf.canvas.withValues(alpha: 0),
              tf.canvas.withValues(alpha: 0.92),
            ],
            stops: const [0, 0.55],
          ),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(24, 18, 24, 10),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: FrostedGlass(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _GlassTabItem(
                          icon: CupertinoIcons.lock_shield,
                          selectedIcon: CupertinoIcons.lock_shield_fill,
                          label: 'Vault',
                          selected: _tab == 0,
                          onTap: () => _select(0),
                        ),
                      ),
                      Expanded(
                        child: _GlassTabItem(
                          icon: CupertinoIcons.person_2,
                          selectedIcon: CupertinoIcons.person_2_fill,
                          label: 'Family',
                          selected: _tab == 1,
                          badge: hasNearby,
                          onTap: () => _select(1),
                        ),
                      ),
                      Expanded(
                        child: _GlassTabItem(
                          icon: CupertinoIcons.gear,
                          selectedIcon: CupertinoIcons.gear_solid,
                          label: 'Settings',
                          selected: _tab == 2,
                          onTap: () => _select(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassTabItem extends StatelessWidget {
  const _GlassTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final color = selected ? tf.accent : tf.inkPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: badge ? '$label, family phone nearby' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
          decoration: BoxDecoration(
            color: selected
                ? tf.inkPrimary.withValues(alpha: context.isDark ? 0.12 : 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? selectedIcon : icon, size: 23, color: color),
                  if (badge)
                    Positioned(
                      top: -1,
                      right: -5,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: tf.ok,
                          shape: BoxShape.circle,
                          border: Border.all(color: tf.surface, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                  letterSpacing: 0.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final fg = selected ? Colors.white : tf.inkPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? tf.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: 21,
                  color: selected ? Colors.white : tf.accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: context.type.body.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (badge)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : tf.ok,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// iPad: the vault list (with its own navigation) beside the selected item.
class _VaultSplit extends StatelessWidget {
  const _VaultSplit({required this.selected});

  final ValueNotifier<String?> selected;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return DetailHost(
      selected: selected,
      child: Row(
        children: [
          SizedBox(
            width: 420,
            child: Navigator(
              onGenerateRoute: (_) =>
                  CupertinoPageRoute<void>(builder: (_) => const VaultTab()),
            ),
          ),
          Container(width: 0.5, color: tf.hairline),
          Expanded(
            child: ValueListenableBuilder<String?>(
              valueListenable: selected,
              builder: (context, id, _) => id == null
                  ? Scaffold(
                      backgroundColor: tf.canvas,
                      body: const Center(
                        child: EmptyState(
                          icon: CupertinoIcons.doc_text_search,
                          title: 'Choose an item',
                          message:
                              'Pick something from your vault to see its '
                              'details here.',
                        ),
                      ),
                    )
                  : ItemDetailScreen(key: ValueKey(id), itemId: id),
            ),
          ),
        ],
      ),
    );
  }
}
