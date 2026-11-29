import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/templates.dart';
import '../theme.dart';
import 'brand_mark.dart';

/// Twofold's component kit. It follows Apple's Human Interface Guidelines
/// (inset grouped lists, large titles, Settings-style icon tiles, pull-down
/// menus, alerts) so the app feels native on iPhone and iPad, while staying
/// one coherent design on Android.

/// True where Apple's conventions apply (alerts, menus, wording).
bool isApple(BuildContext context) {
  final p = Theme.of(context).platform;
  return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

/// iOS push navigation with the swipe-back gesture.
Route<T> appRoute<T>(Widget page, {bool modal = false}) =>
    CupertinoPageRoute<T>(builder: (_) => page, fullscreenDialog: modal);

/// Centres content on iPad and wide windows; edge to edge on phones.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child, this.maxWidth = 700});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// The same constraint for sliver lists.
class SliverResponsive extends StatelessWidget {
  const SliverResponsive({
    super.key,
    required this.sliver,
    this.maxWidth = 700,
  });

  final Widget sliver;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final extra = (constraints.crossAxisExtent - maxWidth).clamp(
        0.0,
        double.infinity,
      );
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: extra / 2),
        sliver: sliver,
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Pages
// ---------------------------------------------------------------------------

/// A page with an iOS large title that collapses into the navigation bar as
/// the content scrolls. Used for tab roots and most pushed screens.
class TfPage extends StatelessWidget {
  const TfPage({
    super.key,
    required this.title,
    required this.slivers,
    this.actions = const [],
    this.leading,
    this.onRefresh,
    this.largeTitle = true,
    this.isTabRoot = false,
    this.previousPageTitle,
    this.bottomPadding = 40,
    this.backgroundColor,
    this.bottomBar,
  });

  final String title;
  final List<Widget> slivers;

  /// Pinned under the content, e.g. a [BottomActionBar].
  final Widget? bottomBar;
  final List<Widget> actions;
  final Widget? leading;
  final Future<void> Function()? onRefresh;
  final bool largeTitle;
  final bool isTabRoot;
  final String? previousPageTitle;
  final double bottomPadding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final trailing = actions.isEmpty
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, a) in actions.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                a,
              ],
            ],
          );
    final barColor = (backgroundColor ?? tf.canvas).withValues(alpha: 0.86);
    // iOS 26 bars have no hairline; content blurs under them instead.
    const Border? border = null;
    const barPadding = EdgeInsetsDirectional.only(start: 8, end: 16);
    final body = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        if (largeTitle)
          CupertinoSliverNavigationBar(
            largeTitle: Text(title, maxLines: 1),
            leading: leading,
            previousPageTitle: previousPageTitle,
            trailing: trailing,
            backgroundColor: barColor,
            border: border,
            transitionBetweenRoutes: !isTabRoot,
            padding: barPadding,
          ),
        if (onRefresh != null)
          CupertinoSliverRefreshControl(onRefresh: onRefresh),
        ...slivers,
        SliverToBoxAdapter(
          child: SizedBox(
            height: bottomPadding + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
    return Scaffold(
      backgroundColor: backgroundColor ?? tf.canvas,
      appBar: largeTitle
          ? null
          : CupertinoNavigationBar(
              middle: Text(title, maxLines: 1),
              leading: leading,
              previousPageTitle: previousPageTitle,
              trailing: trailing,
              backgroundColor: barColor,
              border: border,
              transitionBetweenRoutes: !isTabRoot,
              padding: barPadding,
            ),
      body: body,
      bottomNavigationBar: bottomBar,
    );
  }
}

/// A round glass button for navigation bars (iOS 26 style).
class TfNavButton extends StatelessWidget {
  const TfNavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.prominent = false,
    this.busy = false,
  });

  final IconData icon;

  /// Spoken by VoiceOver and used as the tooltip.
  final String label;
  final VoidCallback? onPressed;

  /// Filled with the accent colour, for the screen's main action.
  final bool prominent;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final fg = prominent ? tf.accentFg : tf.inkPrimary;
    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.manual,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        enabled: onPressed != null,
        child: PressScale(
          onTap: busy || onPressed == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: prominent ? tf.accent : tf.surface.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: prominent
                  ? null
                  : Border.all(color: tf.hairline, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: context.isDark ? 0.3 : 0.06,
                  ),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: busy
                ? CupertinoActivityIndicator(radius: 8, color: fg)
                : Icon(icon, size: 19, color: fg),
          ),
        ),
      ),
    );
  }
}

/// A text button for navigation bars, e.g. Cancel and Save.
class TfNavTextButton extends StatelessWidget {
  const TfNavTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.bold = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool bold;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    minimumSize: const Size(44, 44),
    onPressed: onPressed,
    child: Text(
      label,
      style: TextStyle(
        fontSize: 17,
        letterSpacing: -0.43,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        color: onPressed == null ? context.tf.inkTertiary : context.tf.accent,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Grouped lists
// ---------------------------------------------------------------------------

/// An inset grouped section, as in iOS Settings: an optional header, rows
/// on one rounded surface with hairline separators, and an optional footer.
class TfSection extends StatelessWidget {
  const TfSection({
    super.key,
    required this.children,
    this.header,
    this.headerTrailing,
    this.footer,
    this.dividerInset,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.topGap = 24,
  });

  final List<Widget> children;
  final String? header;
  final Widget? headerTrailing;
  final String? footer;

  /// Where separators start. Defaults to the text column of the rows.
  final double? dividerInset;
  final EdgeInsetsGeometry margin;
  final double topGap;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final rows = children.where((w) => w is! SizedBox).toList();
    final inset =
        dividerInset ??
        (rows.any((r) => r is TfRow && r.leading != null) ? 60.0 : 16.0);
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: topGap),
          if (header != null || headerTrailing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        (header ?? '').toUpperCase(),
                        style: context.type.footnoteSecondary.copyWith(
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                  ?headerTrailing,
                ],
              ),
            ),
          if (rows.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Material(
                color: tf.surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      rows[i],
                      if (i < rows.length - 1)
                        Padding(
                          padding: EdgeInsetsDirectional.only(start: inset),
                          child: Container(height: 0.5, color: tf.hairline),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
              child: Text(footer!, style: context.type.footnoteSecondary),
            ),
        ],
      ),
    );
  }
}

enum TfAccessory { none, chevron, external, check }

/// One row in a [TfSection].
class TfRow extends StatelessWidget {
  const TfRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.leading,
    this.trailing,
    this.accessory = TfAccessory.chevron,
    this.onTap,
    this.onLongPress,
    this.destructive = false,
    this.tinted = false,
    this.subtitleColor,
    this.centered = false,
    this.maxSubtitleLines = 3,
  });

  final String title;
  final String? subtitle;

  /// Secondary text on the trailing side, e.g. the current choice.
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final TfAccessory accessory;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool destructive;

  /// Accent-coloured title, for action rows like "Add a field".
  final bool tinted;
  final Color? subtitleColor;
  final bool centered;
  final int maxSubtitleLines;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final enabled = onTap != null || trailing != null;
    final titleColor = destructive
        ? tf.danger
        : tinted
        ? tf.accent
        : enabled || accessory == TfAccessory.none
        ? tf.inkPrimary
        : tf.inkTertiary;
    final accessoryIcon = switch (accessory) {
      TfAccessory.chevron when onTap != null => Icon(
        CupertinoIcons.chevron_forward,
        size: 17,
        color: tf.inkTertiary.withValues(alpha: 0.75),
      ),
      TfAccessory.external when onTap != null => Icon(
        CupertinoIcons.arrow_up_right,
        size: 15,
        color: tf.inkTertiary,
      ),
      TfAccessory.check => Icon(
        CupertinoIcons.checkmark_alt,
        size: 20,
        color: tf.accent,
      ),
      _ => null,
    };
    return Semantics(
      button: onTap != null,
      selected: accessory == TfAccessory.check,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 14, 10),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: centered
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textAlign: centered ? TextAlign.center : null,
                        style: context.type.body.copyWith(color: titleColor),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle!,
                          maxLines: maxSubtitleLines,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.subhead.copyWith(
                            color: subtitleColor ?? tf.inkSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        value!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: context.type.bodySecondary,
                      ),
                    ),
                  ),
                ],
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                if (accessoryIcon != null) ...[
                  const SizedBox(width: 8),
                  accessoryIcon,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A Settings-style icon: a white glyph on a solid rounded tile.
class TfIconTile extends StatelessWidget {
  const TfIconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: color,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.27),
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.6, color: Colors.white),
    ),
  );
}

/// Apple's system palette for icon tiles (light / dark variants).
abstract final class TfTint {
  static Color _pick(BuildContext c, int light, int dark) =>
      Color(c.isDark ? dark : light);
  static Color blue(BuildContext c) => _pick(c, 0xFF007AFF, 0xFF0A84FF);
  static Color green(BuildContext c) => _pick(c, 0xFF34C759, 0xFF30D158);
  static Color orange(BuildContext c) => _pick(c, 0xFFFF9500, 0xFFFF9F0A);
  static Color red(BuildContext c) => _pick(c, 0xFFFF3B30, 0xFFFF453A);
  static Color purple(BuildContext c) => _pick(c, 0xFFAF52DE, 0xFFBF5AF2);
  static Color teal(BuildContext c) => _pick(c, 0xFF30B0C7, 0xFF40C8E0);
  static Color indigo(BuildContext c) => _pick(c, 0xFF5856D6, 0xFF5E5CE6);
  static Color pink(BuildContext c) => _pick(c, 0xFFFF2D55, 0xFFFF375F);
  static Color gray(BuildContext c) => _pick(c, 0xFF8E8E93, 0xFF8E8E93);
  static Color graphite(BuildContext c) => _pick(c, 0xFF636366, 0xFF636366);
  static Color amber(BuildContext c) => _pick(c, 0xFFF2A900, 0xFFF5B700);
}

/// The icon tile for a category.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.category,
    this.size = 30,
    this.iconSize,
  });

  final Category category;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) => TfIconTile(
    icon: category.icon,
    color: category.tint(context),
    size: size,
  );
}

/// The icon tile for one kind of item (more specific than its category).
class TemplateBadge extends StatelessWidget {
  const TemplateBadge({super.key, required this.template, this.size = 30});

  final ItemTemplate template;
  final double size;

  @override
  Widget build(BuildContext context) => TfIconTile(
    icon: template.icon,
    color: template.category.tint(context),
    size: size,
  );
}

/// Kept for screens that still show a soft tonal icon (empty states).
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.iconColor,
    this.size = 34,
    this.iconSize = 17,
  });

  final IconData icon;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: backgroundColor ?? tf.surfaceSubtle,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(size * 0.27),
          ),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: iconSize, color: iconColor ?? tf.inkPrimary),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menus and alerts
// ---------------------------------------------------------------------------

class TfMenuAction {
  const TfMenuAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool destructive;
}

/// An iOS pull-down menu, opened from a "•••" button or any [child].
class TfMenuButton extends StatelessWidget {
  const TfMenuButton({
    super.key,
    required this.actions,
    this.label = 'More',
    this.icon = CupertinoIcons.ellipsis,
    this.child,
  });

  final List<TfMenuAction> actions;
  final String label;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return CupertinoMenuAnchor(
      menuChildren: [
        for (final a in actions)
          CupertinoMenuItem(
            isDestructiveAction: a.destructive,
            trailing: a.icon == null ? null : Icon(a.icon),
            onPressed: a.onPressed,
            child: Text(a.label),
          ),
      ],
      builder: (context, controller, _) => child == null
          ? TfNavButton(
              icon: icon,
              label: label,
              onPressed: () =>
                  controller.isOpen ? controller.close() : controller.open(),
            )
          : GestureDetector(
              onTap: () => controller.open(),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: tf.accent),
                child: child!,
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small pieces
// ---------------------------------------------------------------------------

/// A gentle press-down scale for tappable cards.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onLongPress: widget.onLongPress,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// A plain rounded card on the grouped background.
class TfCard extends StatelessWidget {
  const TfCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: ShapeDecoration(
        color: color ?? context.tf.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: PressScale(haptic: true, onTap: onTap, child: card),
    );
  }
}

/// A small coloured status label.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.showDot = false,
  });

  final String label;
  final Color color;
  final Color? backgroundColor;
  final bool showDot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: backgroundColor ?? color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.08,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Translucent blurred material, used by the floating tab bar.
class FrostedGlass extends StatelessWidget {
  const FrostedGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final dark = context.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.45 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              color: tf.glassTint,
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.10 : 0.6),
                width: 0.75,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A full-width primary button that stays above the home indicator.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child, this.secondary});

  final Widget child;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tf.canvas.withValues(alpha: 0), tf.canvas, tf.canvas],
          stops: const [0, 0.28, 1],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: ResponsiveBody(
        maxWidth: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [child, ?secondary],
        ),
      ),
    );
  }
}

/// A large, centred message for empty screens.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46, color: tf.inkTertiary.withValues(alpha: 0.7)),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: context.type.title3),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: context.type.subheadSecondary,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

/// A round avatar with the person's initial, coloured by their name.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  static const _gradients = [
    [Color(0xFF5E9BFF), Color(0xFF2D5BD0)],
    [Color(0xFFFFB259), Color(0xFFE8752A)],
    [Color(0xFF6FD69C), Color(0xFF239C62)],
    [Color(0xFFC88BFF), Color(0xFF8A4FD8)],
    [Color(0xFFFF8FA6), Color(0xFFE0406A)],
    [Color(0xFF6ED3E0), Color(0xFF2397AE)],
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final g = _gradients[name.hashCode.abs() % _gradients.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: g,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Transitional names, removed once every screen uses the kit above.
// ---------------------------------------------------------------------------

/// A grouped surface without a header (see [TfSection]).
class InsetGroup extends StatelessWidget {
  const InsetGroup({
    super.key,
    required this.children,
    this.dividerIndent = 16,
    this.radius = 18,
    this.backgroundColor,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final double dividerIndent;
  final double radius;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => TfSection(
    margin: EdgeInsets.zero,
    topGap: 0,
    dividerInset: dividerIndent,
    children: children,
  );
}

class CircleActionButton extends StatelessWidget {
  const CircleActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final bool busy;

  @override
  Widget build(BuildContext context) => TfNavButton(
    icon: icon,
    label: tooltip,
    onPressed: onPressed,
    prominent: filled,
    busy: busy,
  );
}

class HeaderPillButton extends StatelessWidget {
  const HeaderPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TfNavButton(
    icon: icon,
    label: label,
    onPressed: onPressed,
    prominent: true,
  );
}
