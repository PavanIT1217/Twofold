import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/ios_primitives.dart';
import 'create_vault_screen.dart';
import 'restore_screen.dart';

/// First launch: what Twofold is, in plain words, and three ways in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    void go(Widget page) {
      HapticFeedback.lightImpact();
      Navigator.push(context, appRoute<void>(page));
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ResponsiveBody(
                maxWidth: 520,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FloatingEmblem(),
                      const SizedBox(height: 26),
                      Semantics(
                        header: true,
                        child: Column(
                          children: [
                            Text(
                              'Fold it away.',
                              textAlign: TextAlign.center,
                              style: displaySerif(context, size: 40),
                            ),
                            Text(
                              'Together.',
                              textAlign: TextAlign.center,
                              style: displaySerif(
                                context,
                                size: 40,
                                color: tf.gold,
                                style: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'One private place for your family\'s passwords, '
                        'policies and property papers, shared only with the '
                        'people you pair with.',
                        textAlign: TextAlign.center,
                        style: context.type.bodySecondary,
                      ),
                      const SizedBox(height: 28),
                      const _Promise(
                        icon: CupertinoIcons.lock_fill,
                        tint: 0,
                        title: 'Encrypted on your phones',
                        text: 'Only your family\'s phones can open it.',
                      ),
                      const _Promise(
                        icon: CupertinoIcons.wifi,
                        tint: 1,
                        title: 'No servers, no accounts',
                        text: 'Phones sync directly on your home Wi-Fi.',
                      ),
                      const _Promise(
                        icon: CupertinoIcons.heart_fill,
                        tint: 2,
                        title: 'Ready for a bad day',
                        text:
                            'Policies, helplines and what to do, in one place.',
                      ),
                      const SizedBox(height: 28),
                      FilledButton(
                        onPressed: () =>
                            go(const CreateVaultScreen(joining: false)),
                        child: const Text('Create a family vault'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () =>
                            go(const CreateVaultScreen(joining: true)),
                        child: const Text('Join my family\'s vault'),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () => go(const RestoreScreen()),
                        child: const Text('Restore from a backup'),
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

class _Promise extends StatelessWidget {
  const _Promise({
    required this.icon,
    required this.tint,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final int tint;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = switch (tint) {
      0 => TfTint.blue(context),
      1 => TfTint.green(context),
      _ => TfTint.pink(context),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TfIconTile(icon: icon, color: color, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.type.headline),
                Text(text, style: context.type.subheadSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The emblem rises into place once (instantly when Reduce Motion is on).
class _FloatingEmblem extends StatelessWidget {
  const _FloatingEmblem();

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
        ),
      ),
      child: const TwofoldEmblem(size: 92),
    ),
  );
}
