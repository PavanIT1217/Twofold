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

/// The unlocked app: Vault, Family and Settings tabs with a floating frosted
/// glass tab bar on phones and an adaptive sidebar on tablets.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void _select(int index) {
    if (_tab == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hasNearby = app.nearby.isNotEmpty;
    final wide = MediaQuery.sizeOf(context).width >= 768;

    const pages = [VaultTab(), FamilyTab(), SettingsTab()];

    if (wide) {
      final tf = context.tf;
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 224,
              decoration: BoxDecoration(
                color: tf.surface,
                border: Border(right: BorderSide(color: tf.hairline)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const TwofoldEmblem(size: 34, elevated: false),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Twofold',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: displaySerif(context, size: 22),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _SidebarItem(
                        icon: CupertinoIcons.lock_shield,
                        selectedIcon: CupertinoIcons.lock_shield_fill,
                        label: 'Vault',
                        selected: _tab == 0,
                        onTap: () => _select(0),
                      ),
                      const SizedBox(height: 6),
                      _SidebarItem(
                        icon: CupertinoIcons.person_2,
                        selectedIcon: CupertinoIcons.person_2_fill,
                        label: 'Family',
                        selected: _tab == 1,
                        badge: hasNearby,
                        onTap: () => _select(1),
                      ),
                      const SizedBox(height: 6),
                      _SidebarItem(
                        icon: CupertinoIcons.gear,
                        selectedIcon: CupertinoIcons.gear_solid,
                        label: 'Settings',
                        selected: _tab == 2,
                        onTap: () => _select(2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(index: _tab, children: pages),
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
    return Material(
      color: selected ? tf.accentSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 20,
                color: selected ? tf.accent : tf.inkSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? tf.accent : tf.inkPrimary,
                  ),
                ),
              ),
              if (badge)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: tf.ok,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
