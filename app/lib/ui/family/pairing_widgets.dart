import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../sync/pairing.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/ios_primitives.dart';

/// This phone's pairing QR code.
class MyCodeCard extends StatelessWidget {
  const MyCodeCard({super.key, required this.caption});

  final String caption;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<PairingCode>(
      // Rebuilt when the controller changes, so the Wi-Fi port is current.
      future: app.myPairingCode(),
      builder: (context, snapshot) {
        final code = snapshot.data;
        return TfCard(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            children: [
              Semantics(
                label: 'QR code for pairing. Let the other phone scan it.',
                image: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: ShapeDecoration(
                    color: Colors.white,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: code == null
                      ? const SizedBox(
                          width: 210,
                          height: 210,
                          child: Center(child: CupertinoActivityIndicator()),
                        )
                      : QrImageView(
                          data: code.encode(),
                          size: 210,
                          padding: EdgeInsets.zero,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Brand.ink,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.circle,
                            color: Brand.ink,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                caption,
                textAlign: TextAlign.center,
                style: context.type.subheadSecondary,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Two phones that slide together and lock with a gold fold when [joined].
/// The illustration behind every pairing step.
class TwoPhones extends StatelessWidget {
  const TwoPhones({super.key, this.joined = false, this.height = 110});

  final bool joined;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final w = height * 0.5;
    final gap = joined ? -w * 0.12 : w * 0.45;
    Widget phone(Color body, Color screen, {required bool left}) => Container(
      width: w,
      height: height,
      decoration: ShapeDecoration(
        color: body,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(w * 0.24),
        ),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.4 : 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(w * 0.07),
      child: Container(
        decoration: ShapeDecoration(
          color: screen,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(w * 0.18),
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          left ? CupertinoIcons.lock_fill : CupertinoIcons.lock_fill,
          size: w * 0.32,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: height + 8,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedSlide(
              offset: Offset(-(w + gap) / 2 / w, 0),
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              child: Transform.rotate(
                angle: joined ? 0 : -0.12,
                child: phone(tf.heroStart, tf.heroEnd, left: true),
              ),
            ),
            AnimatedSlide(
              offset: Offset((w + gap) / 2 / w, 0),
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              child: Transform.rotate(
                angle: joined ? 0 : 0.12,
                child: phone(
                  const Color(0xFF2A2B31),
                  const Color(0xFF3B3D45),
                  left: false,
                ),
              ),
            ),
            AnimatedScale(
              scale: joined ? 1.15 : 0.9,
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              child: Container(
                width: w * 0.56,
                height: w * 0.56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: joined ? tf.ok : Brand.gold,
                  border: Border.all(color: tf.surface, width: 3),
                ),
                alignment: Alignment.center,
                child: Icon(
                  joined ? CupertinoIcons.checkmark_alt : CupertinoIcons.link,
                  size: w * 0.28,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Numbered step title used by both sides of pairing.
class PairingStep extends StatelessWidget {
  const PairingStep({
    super.key,
    required this.step,
    required this.of,
    required this.title,
    required this.message,
  });

  final int step;
  final int of;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
    child: Column(
      children: [
        Text(
          'STEP $step OF $of',
          style: context.type.footnote.copyWith(
            color: context.tf.accent,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(title, textAlign: TextAlign.center, style: context.type.title1),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.type.bodySecondary,
        ),
      ],
    ),
  );
}

/// Opens the camera and returns the first Twofold pairing code it sees.
Future<PairingCode?> scanPairingCode(BuildContext context) =>
    Navigator.push<PairingCode>(context, appRoute(const _ScanScreen()));

class _ScanScreen extends StatefulWidget {
  const _ScanScreen();

  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  final _scanner = MobileScannerController();
  bool _done = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final code = PairingCode.tryParse(barcode.rawValue ?? '');
      if (code != null) {
        _done = true;
        HapticFeedback.mediumImpact();
        Navigator.pop(context, code);
        return;
      }
    }
  }

  Future<void> _toggleTorch() async {
    HapticFeedback.selectionClick();
    await _scanner.toggleTorch();
    if (mounted) setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scanner,
              onDetect: _onDetect,
              errorBuilder: (context, error) {
                final denied =
                    error.errorCode == MobileScannerErrorCode.permissionDenied;
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.camera_fill,
                          size: 46,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          denied
                              ? 'Camera access is turned off'
                              : 'Could not start the camera',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          denied
                              ? 'Allow Camera for Twofold in your phone\'s Settings to '
                                    'scan your family\'s pairing code.'
                              : (error.errorDetails?.message ??
                                    'Close other apps using the camera and try again.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.1,
                            ),
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Go back'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            // Cutout reticle with burnished gold corner brackets
            const IgnorePointer(
              child: CustomPaint(painter: _ScannerOverlayPainter()),
            ),
            // Top bar with Close & instruction pill
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ScannerGlassCircle(
                          icon: CupertinoIcons.xmark,
                          tooltip: 'Close',
                          onTap: () => Navigator.pop(context),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: const Text(
                                'Scan their Twofold code',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _ScannerGlassCircle(
                          icon: _torchOn
                              ? CupertinoIcons.bolt_fill
                              : CupertinoIcons.bolt,
                          tooltip: 'Flashlight',
                          active: _torchOn,
                          onTap: _toggleTorch,
                        ),
                      ],
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: const Text(
                            'Align the QR code inside the frame',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerGlassCircle extends StatelessWidget {
  const _ScannerGlassCircle({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: active ? Colors.white : Colors.black.withValues(alpha: 0.55),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  icon,
                  size: 19,
                  color: active ? Colors.black : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  const _ScannerOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cutoutSize = (size.shortestSide * 0.68).clamp(210.0, 280.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: cutoutSize,
      height: cutoutSize,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(26));

    // Dimmed surround with clean cutout
    final bg = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(bg, Paint()..color = Colors.black.withValues(alpha: 0.58));

    // Crisp gold corner brackets
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const arm = 26.0;
    const r = 24.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.top + arm)
        ..lineTo(rect.left, rect.top + r)
        ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
        ..lineTo(rect.left + arm, rect.top),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - arm, rect.top)
        ..lineTo(rect.right - r, rect.top)
        ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
        ..lineTo(rect.right, rect.top + arm),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - arm)
        ..lineTo(rect.left, rect.bottom - r)
        ..quadraticBezierTo(rect.left, rect.bottom, rect.left + r, rect.bottom)
        ..lineTo(rect.left + arm, rect.bottom),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - arm, rect.bottom)
        ..lineTo(rect.right - r, rect.bottom)
        ..quadraticBezierTo(
          rect.right,
          rect.bottom,
          rect.right,
          rect.bottom - r,
        )
        ..lineTo(rect.right, rect.bottom - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The pair number both phones show. People compare it out loud, so it's
/// large and grouped like a phone number.
class PairNumberView extends StatelessWidget {
  const PairNumberView({super.key, required this.groups});

  final List<String> groups;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Semantics(
      label:
          'Pair number: ${groups.map((g) => g.split('').join(' ')).join(', ')}',
      excludeSemantics: true,
      child: TfCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          children: [
            Text('Pair number', style: context.type.footnoteSecondary),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final g in groups)
                  Text(
                    g,
                    style: monoStyle(
                      context,
                      size: 30,
                      weight: FontWeight.w700,
                      letterSpacing: 2,
                      color: tf.inkPrimary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
