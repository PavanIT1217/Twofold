import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/templates.dart';
import '../theme.dart';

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

/// Curated vector icon & heritage tonal palette for every vault category,
/// replacing raw system emojis across the entire UI.
extension CategoryVisuals on Category {
  IconData get icon => switch (this) {
    Category.insurance => CupertinoIcons.shield_lefthalf_fill,
    Category.property => CupertinoIcons.house_fill,
    Category.banking => Icons.account_balance_rounded,
    Category.investments => CupertinoIcons.graph_square_fill,
    Category.passwords => Icons.key_rounded,
    Category.ids => CupertinoIcons.person_crop_rectangle_fill,
    Category.vehicles => CupertinoIcons.car_detailed,
    Category.contacts => CupertinoIcons.phone_fill,
    Category.notes => CupertinoIcons.doc_text_fill,
  };

  /// Tonal icon-well tint & icon foreground, balanced for Light and Dark modes.
  ({Color bg, Color fg}) colors(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (this) {
      Category.insurance => (
        bg: dark ? const Color(0x2660A5FA) : const Color(0xFFE7EFFA),
        fg: dark ? const Color(0xFF8CC1FF) : const Color(0xFF1B4580),
      ),
      Category.property => (
        bg: dark ? const Color(0x26FB923C) : const Color(0xFFF9ECE2),
        fg: dark ? const Color(0xFFFAB074) : const Color(0xFFA84C1C),
      ),
      Category.banking => (
        bg: dark ? const Color(0x2434D399) : const Color(0xFFE4F3EC),
        fg: dark ? const Color(0xFF5CE0B0) : const Color(0xFF176B4B),
      ),
      Category.investments => (
        bg: dark ? const Color(0x242DD4BF) : const Color(0xFFE3F3F2),
        fg: dark ? const Color(0xFF5EEAD4) : const Color(0xFF0F6B66),
      ),
      Category.passwords => (
        bg: dark ? const Color(0x26F0C45C) : const Color(0xFFF8EED8),
        fg: dark ? const Color(0xFFF4CC6C) : const Color(0xFF9C690E),
      ),
      Category.ids => (
        bg: dark ? const Color(0x26A78BFA) : const Color(0xFFEEEAF9),
        fg: dark ? const Color(0xFFC4B0FF) : const Color(0xFF563EA8),
      ),
      Category.vehicles => (
        bg: dark ? const Color(0x2638BDF8) : const Color(0xFFE4F1F8),
        fg: dark ? const Color(0xFF7DD3FC) : const Color(0xFF1A5E85),
      ),
      Category.contacts => (
        bg: dark ? const Color(0x26FB7185) : const Color(0xFFFCE9ED),
        fg: dark ? const Color(0xFFFDA4AF) : const Color(0xFFAA304A),
      ),
      Category.notes => (
        bg: dark ? const Color(0x26CBD5E1) : const Color(0xFFEEEAE2),
        fg: dark ? const Color(0xFFCBD5E1) : const Color(0xFF4F5565),
      ),
    };
  }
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
