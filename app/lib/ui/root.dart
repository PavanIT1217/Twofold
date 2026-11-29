import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import 'app_scope.dart';
import 'home/home_shell.dart';
import 'onboarding/join_screen.dart';
import 'onboarding/recovery_kit_screen.dart';
import 'onboarding/welcome_screen.dart';
import 'theme.dart';
import 'unlock_screen.dart';
import 'widgets/brand_mark.dart';

/// Picks the screen for the app's current stage, animates cleanly between
/// locked and unlocked states, and locks the vault when the app has been in
/// the background longer than the auto-lock time.
class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  late final AppLifecycleListener _lifecycle;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (!AppScope.read(context).awayOnPurpose) _hiddenAt = DateTime.now();
      },
      onShow: _onShow,
    );
  }

  void _onShow() {
    final app = AppScope.read(context);
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null || app.awayOnPurpose) return;
    final away = DateTime.now().difference(hiddenAt);
    if (away.inSeconds >= app.settings.autoLockSeconds) {
      // Close any open screens so nothing private is left on the stack.
      Navigator.of(context).popUntil((r) => r.isFirst);
      app.lock();
    } else if (app.stage == AppStage.open || app.stage == AppStage.joining) {
      app.onAppResumed();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final Widget screen;
    if (app.pendingRecoveryKey != null &&
        (app.stage == AppStage.open || app.stage == AppStage.joining)) {
      screen = const RecoveryKitScreen(
        key: ValueKey('recovery_kit'),
        firstTime: true,
      );
    } else {
      screen = switch (app.stage) {
        AppStage.loading => const _LaunchSplash(key: ValueKey('loading')),
        AppStage.welcome => const WelcomeScreen(key: ValueKey('welcome')),
        AppStage.locked => const UnlockScreen(key: ValueKey('locked')),
        AppStage.joining => const JoinScreen(key: ValueKey('joining')),
        AppStage.open => const HomeShell(key: ValueKey('open')),
      };
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: screen,
    );
  }
}

class _LaunchSplash extends StatelessWidget {
  const _LaunchSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Brand.ink,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TwofoldEmblem(size: 72),
            SizedBox(height: 20),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Brand.gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
