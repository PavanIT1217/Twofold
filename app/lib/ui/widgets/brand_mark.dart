import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/templates.dart';
import '../theme.dart';
import 'ios_primitives.dart';

/// Custom-painted Twofold folded-document keyhole emblem, rendered cleanly at
/// any DPI without raster assets.
class TwofoldEmblem extends StatelessWidget {
  const TwofoldEmblem({super.key, this.size = 56, this.elevated = true});

  final double size;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: elevated
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.26),
              boxShadow: [
                BoxShadow(
                  color: Brand.ink.withValues(alpha: 0.28),
                  blurRadius: size * 0.35,
                  offset: Offset(0, size * 0.14),
                ),
              ],
            )
          : null,
      child: CustomPaint(
        size: Size.square(size),
        painter: _TwofoldEmblemPainter(),
      ),
    );
  }
}

class _TwofoldEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    final outerRect = Offset.zero & size;
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(16 * s),
    );

    // Rich heritage navy gradient tile
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF27456E), Color(0xFF12233D)],
      ).createShader(outerRect);
    canvas.drawRRect(outerRRect, bgPaint);

    // Subtle specular rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * s
      ..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        outerRect.deflate(0.6 * s),
        Radius.circular(15.4 * s),
      ),
      rimPaint,
    );

    // Folded cream archival sheet
    final sheetPath = Path()
      ..moveTo(18 * s, 14 * s)
      ..lineTo(38 * s, 14 * s)
      ..lineTo(50 * s, 26 * s)
      ..lineTo(50 * s, 46 * s)
      ..quadraticBezierTo(50 * s, 50 * s, 46 * s, 50 * s)
      ..lineTo(18 * s, 50 * s)
      ..quadraticBezierTo(14 * s, 50 * s, 14 * s, 46 * s)
      ..lineTo(14 * s, 18 * s)
      ..quadraticBezierTo(14 * s, 14 * s, 18 * s, 14 * s)
      ..close();

    canvas.drawShadow(
      sheetPath,
      Colors.black.withValues(alpha: 0.35),
      3 * s,
      false,
    );
    final sheetPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFDF9F0), Color(0xFFEDE4D2)],
      ).createShader(Rect.fromLTWH(14 * s, 14 * s, 36 * s, 36 * s));
    canvas.drawPath(sheetPath, sheetPaint);

    // Soft cast shadow beneath gold dog-ear fold
    final foldShadow = Path()
      ..moveTo(38 * s, 14 * s)
      ..lineTo(38 * s, 25 * s)
      ..quadraticBezierTo(38 * s, 29 * s, 42 * s, 29 * s)
      ..lineTo(50 * s, 29 * s)
      ..lineTo(50 * s, 26 * s)
      ..close();
    canvas.drawPath(
      foldShadow,
      Paint()..color = const Color(0xFF14243E).withValues(alpha: 0.14),
    );

    // Burnished gold folded corner
    final foldPath = Path()
      ..moveTo(38 * s, 14 * s)
      ..lineTo(38 * s, 22 * s)
      ..quadraticBezierTo(38 * s, 26 * s, 42 * s, 26 * s)
      ..lineTo(50 * s, 26 * s)
      ..close();
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFF7D67C), Color(0xFFC98D20)],
      ).createShader(Rect.fromLTWH(38 * s, 14 * s, 12 * s, 12 * s));
    canvas.drawPath(foldPath, goldPaint);

    // Keyhole silhouette
    final keyholePaint = Paint()..color = const Color(0xFF183153);
    canvas.drawCircle(Offset(32 * s, 34.5 * s), 4.7 * s, keyholePaint);
    final stemPath = Path()
      ..moveTo(30.1 * s, 37.5 * s)
      ..lineTo(33.9 * s, 37.5 * s)
      ..lineTo(35.3 * s, 45.2 * s)
      ..lineTo(28.7 * s, 45.2 * s)
      ..close();
    canvas.drawPath(stemPath, keyholePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
