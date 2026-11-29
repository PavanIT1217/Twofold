import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/biometric_unlock.dart';
import 'app_scope.dart';
import 'theme.dart';
import 'widgets/brand_mark.dart';
import 'widgets/common.dart';
import 'widgets/ios_primitives.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _password = TextEditingController();
  final _recovery = TextEditingController();
  bool _useRecovery = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometrics());
  }

  @override
  void dispose() {
    _password.dispose();
    _recovery.dispose();
    super.dispose();
  }

  Future<void> _tryBiometrics() async {
    final app = AppScope.read(context);
    if (!app.settings.biometrics) return;
    try {
      final outcome = await app.unlockWithBiometrics();
      if (!mounted) return;
      if (outcome == BiometricOutcome.unlocked) {
        HapticFeedback.mediumImpact();
      } else if (outcome == BiometricOutcome.invalidated) {
        showMessage(
          context,
          'Biometrics changed on this phone. Unlock with your master password, '
          'then turn biometrics back on in Settings.',
        );
      } else if (outcome == BiometricOutcome.unavailable) {
        showMessage(
          context,
          'Biometric unlock is unavailable right now. Use your master password.',
        );
      }
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _unlock() async {
    final app = AppScope.read(context);
    try {
      if (_useRecovery) {
        await app.unlockWithRecoveryKey(_recovery.text);
      } else {
        await app.unlockWithPassword(_password.text);
      }
      HapticFeedback.mediumImpact();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  bool get _isApplePlatform => !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final biometricLabel = _isApplePlatform
        ? 'Unlock with Face ID / Touch ID'
        : 'Use fingerprint or face';

    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 460,
          child: Center(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: tf.gold.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: const TwofoldEmblem(size: 64),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: StatusPill(
                    label: 'Encrypted on this device',
                    color: tf.ok,
                    backgroundColor: tf.okSoft,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Welcome back, ${app.myName}',
                  style: displaySerif(context, size: 30),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _useRecovery
                      ? 'Enter the recovery key from your printed kit'
                      : 'Your family vault is locked',
                  style: TextStyle(color: tf.inkSecondary, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(18),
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_useRecovery)
                        TextField(
                          controller: _recovery,
                          autofocus: true,
                          autocorrect: false,
                          textCapitalization: TextCapitalization.characters,
                          maxLines: 3,
                          minLines: 2,
                          style: monoStyle(
                            context,
                            size: 16,
                            weight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Recovery key',
                            helperText: 'From your printed recovery kit. Dashes and spaces are optional.',
                          ),
                        )
                      else
                        PasswordField(
                          controller: _password,
                          autofocus: !app.settings.biometrics,
                          onSubmitted: (_) => _unlock(),
                        ),
                      const SizedBox(height: 16),
                      BusyButton(
                        label: 'Unlock',
                        icon: CupertinoIcons.lock_open_fill,
                        onPressed: _unlock,
                      ),
                      if (app.settings.biometrics && !_useRecovery) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _tryBiometrics,
                          icon: Icon(
                            _isApplePlatform
                                ? CupertinoIcons.viewfinder
                                : Icons.fingerprint,
                            size: 20,
                          ),
                          label: Text(biometricLabel),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _useRecovery = !_useRecovery);
                  },
                  child: Text(
                    _useRecovery
                        ? 'Use master password instead'
                        : 'Forgot password? Use recovery key',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
