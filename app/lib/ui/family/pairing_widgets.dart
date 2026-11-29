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

/// This phone's pairing QR code in a tactile archival frame.
class MyCodeCard extends StatelessWidget {
  const MyCodeCard({super.key, required this.caption});

  final String caption;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    return FutureBuilder<PairingCode>(
      // Rebuilt when the controller changes, so the Wi-Fi port is current.
      future: app.myPairingCode(),
      builder: (context, snapshot) {
        final code = snapshot.data;
        return Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: tf.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tf.hairline),
            boxShadow: [
              BoxShadow(
                color: tf.shadow,
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Brand.ink.withValues(alpha: 0.08)),
                ),
                child: code == null
                    ? const SizedBox(
                        width: 220,
                        height: 220,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : QrImageView(
                        data: code.encode(),
                        size: 220,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.circle,
                          color: Brand.ink,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.circle,
                          color: Brand.ink,
                        ),
                      ),
              ),
              const SizedBox(height: 14),
              Text(
                caption,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tf.inkSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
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
            color: active ? Brand.gold : Colors.black.withValues(alpha: 0.55),
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  icon,
                  size: 19,
                  color: active ? Brand.ink : Colors.white,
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
      ..color = Brand.gold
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

/// The pair number both phones show. High-contrast in both Light and Dark mode.
class PairNumberView extends StatelessWidget {
  const PairNumberView({super.key, required this.groups});

  final List<String> groups;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tf.heroStart, tf.heroEnd],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Brand.gold.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          Text(
            'PAIR VERIFICATION NUMBER',
            style: TextStyle(
              color: tf.heroAccent,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final g in groups)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    g,
                    style: monoStyle(
                      context,
                      size: 17.5,
                      color: Brand.gold,
                      weight: FontWeight.w700,
                      letterSpacing: 1.6,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
