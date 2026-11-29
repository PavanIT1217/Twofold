import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/templates.dart';
import '../theme.dart';
import 'ios_primitives.dart';

/// The Twofold app icon (two folded sheets), as used on the Home Screen.
/// Drawn by scripts/generate_icon.swift.
class TwofoldEmblem extends StatelessWidget {
  const TwofoldEmblem({super.key, this.size = 56, this.elevated = true});

  final double size;
  final bool elevated;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.225),
        ),
        shadows: elevated
            ? [
                BoxShadow(
                  color: Brand.ink.withValues(alpha: 0.28),
                  blurRadius: size * 0.35,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(size * 0.225),
        child: Image.asset(
          'assets/brand/icon.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}

/// Icon and tile colour for each category, from Apple's system palette.
extension CategoryVisuals on Category {
  IconData get icon => switch (this) {
    Category.insurance => CupertinoIcons.shield_lefthalf_fill,
    Category.property => CupertinoIcons.house_fill,
    Category.banking => Icons.account_balance_rounded,
    Category.investments => CupertinoIcons.chart_bar_alt_fill,
    Category.passwords => Icons.key_rounded,
    Category.ids => CupertinoIcons.person_crop_rectangle_fill,
    Category.vehicles => CupertinoIcons.car_detailed,
    Category.contacts => CupertinoIcons.phone_fill,
    Category.notes => CupertinoIcons.doc_text_fill,
  };

  Color tint(BuildContext context) => switch (this) {
    Category.insurance => TfTint.blue(context),
    Category.property => TfTint.orange(context),
    Category.banking => TfTint.green(context),
    Category.investments => TfTint.teal(context),
    Category.passwords => TfTint.graphite(context),
    Category.ids => TfTint.purple(context),
    Category.vehicles => TfTint.indigo(context),
    Category.contacts => TfTint.pink(context),
    Category.notes => TfTint.amber(context),
  };
}

/// A more specific icon for each kind of item, so a list of three insurance
/// policies doesn't show three identical shields.
extension TemplateVisuals on ItemTemplate {
  IconData get icon => switch (type) {
    'life_insurance' => CupertinoIcons.heart_fill,
    'health_insurance' => CupertinoIcons.staroflife_fill,
    'vehicle_insurance' => CupertinoIcons.car_fill,
    'home_insurance' => CupertinoIcons.house_alt_fill,
    'property' => CupertinoIcons.building_2_fill,
    'bank_account' => Icons.account_balance_rounded,
    'locker' => CupertinoIcons.lock_fill,
    'deposit' => Icons.savings_rounded,
    'investment' => CupertinoIcons.chart_bar_alt_fill,
    'id_document' => CupertinoIcons.person_crop_rectangle_fill,
    'vehicle' => CupertinoIcons.car_detailed,
    'loan' => Icons.request_quote_rounded,
    'contact' => CupertinoIcons.phone_fill,
    'note' => CupertinoIcons.doc_text_fill,
    'read_first' => CupertinoIcons.book_fill,
    'login' => Icons.key_rounded,
    _ => category.icon,
  };
}

/// Small decorative brass dog-ear fold for signature heirloom hero cards.
class FoldedCornerAccent extends StatelessWidget {
  const FoldedCornerAccent({
    super.key,
    this.size = 26,
    this.color = Brand.gold,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FoldCornerPainter(color),
    );
  }
}

class _FoldCornerPainter extends CustomPainter {
  const _FoldCornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final back = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      back,
      Paint()..color = Colors.black.withValues(alpha: 0.24),
    );

    final flap = Path()
      ..moveTo(0, 0)
      ..lineTo(0, size.height - 6)
      ..quadraticBezierTo(0, size.height, 6, size.height)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(flap, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FoldCornerPainter oldDelegate) =>
      oldDelegate.color != color;
}
