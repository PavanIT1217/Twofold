import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/ios_primitives.dart';
import 'create_vault_screen.dart';
import 'restore_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Brand.ink,
        body: Stack(
          children: [
            // Soft ambient architectural lighting
            Positioned(
              top: -110,
              right: -90,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Brand.gold.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -120,
              left: -100,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Brand.teal.withValues(alpha: 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: ResponsiveBody(
                maxWidth: 520,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 680;
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        compact ? 8 : 16,
                        24,
                        compact ? 14 : 24,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              (constraints.maxHeight - (compact ? 22 : 40))
                                  .clamp(0, double.infinity),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) => Opacity(
                                opacity: value,
                                child: Transform.translate(
                                  offset: Offset(0, 14 * (1 - value)),
                                  child: child,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: compact ? 4 : 12),
                                  _HeroFolioPreview(compact: compact),
                                  SizedBox(height: compact ? 16 : 28),
                                  Row(
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 2,
                                        decoration: BoxDecoration(
                                          color: Brand.gold,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'TWOFOLD FAMILY VAULT',
                                        style: TextStyle(
                                          color: Brand.gold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: compact ? 8 : 14),
                                  Text(
                                    'Fold it away.',
                                    style: displaySerif(
                                      context,
                                      size: compact ? 34 : 42,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Together.',
                                    style: displaySerif(
                                      context,
                                      size: compact ? 34 : 42,
                                      color: Brand.gold,
                                      style: FontStyle.italic,
                                    ),
                                  ),
                                  SizedBox(height: compact ? 10 : 16),
                                  Text(
                                    'Passwords, policies, property papers and "who do I call" notes, '
                                    'encrypted on this phone and shared only with the family you pair with.',
                                    style: TextStyle(
                                      color: const Color(0xFFB3C0D7),
                                      fontSize: compact ? 14 : 15.5,
                                      height: 1.48,
                                    ),
                                  ),
                                  SizedBox(height: compact ? 12 : 20),
                                  const Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _TrustChip(
                                        icon: CupertinoIcons.lock_shield_fill,
                                        label: 'Encrypted on device',
                                      ),
                                      _TrustChip(
                                        icon: Icons.cloud_off_rounded,
                                        label: 'Zero servers',
                                      ),
                                      _TrustChip(
                                        icon: CupertinoIcons.wifi,
                                        label: 'Home Wi-Fi sync',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 18 : 32),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Brand.gold,
                                    foregroundColor: Brand.ink,
                                  ),
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.push(
                                      context,
                                      appRoute<void>(
                                        const CreateVaultScreen(joining: false),
                                      ),
                                    );
                                  },
                                  child: const Text('Create a family vault'),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.06,
                                    ),
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                  ),
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.push(
                                      context,
                                      appRoute<void>(
                                        const CreateVaultScreen(joining: true),
                                      ),
                                    );
                                  },
                                  child: const Text('Join my family\'s vault'),
                                ),
                                const SizedBox(height: 4),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFFB3C0D7),
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.push(
                                      context,
                                      appRoute<void>(const RestoreScreen()),
                                    );
                                  },
                                  child: const Text('Restore from a backup'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroFolioPreview extends StatelessWidget {
  const _HeroFolioPreview({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF172742), Color(0xFF0E182B)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: FoldedCornerAccent(
                size: compact ? 22 : 26,
                color: Brand.gold,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 14 : 18,
                compact ? 14 : 18,
                compact ? 24 : 30,
                compact ? 14 : 18,
              ),
              child: Row(
                children: [
                  TwofoldEmblem(size: compact ? 44 : 56, elevated: false),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Brand.teal,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'XCHACHA20 · PRIVATE',
                              style: monoStyle(
                                context,
                                size: 10.5,
                                color: Brand.teal,
                                weight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Everything your family would need',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Keys stay strictly on paired phones.',
                          style: TextStyle(
                            color: Color(0xFF9AA9C3),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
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

class _TrustChip extends StatelessWidget {
  const _TrustChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Brand.gold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFDDE5F4),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
