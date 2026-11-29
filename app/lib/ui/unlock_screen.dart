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
  String? _biometricName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final name = await AppScope.read(context).biometricName();
      if (mounted) setState(() => _biometricName = name);
      await _tryBiometrics();
    });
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
    final biometric =
        _biometricName ?? (_isApplePlatform ? 'Face ID' : 'fingerprint');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 24, 0, 32),
            child: ResponsiveBody(
              maxWidth: 460,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: TwofoldEmblem(size: 76)),
                  const SizedBox(height: 22),
                  Text(
                    'Welcome back, ${app.myName}',
                    textAlign: TextAlign.center,
                    style: displaySerif(context, size: 30),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.lock_fill, size: 13, color: tf.ok),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _useRecovery
                              ? 'Enter the key from your printed kit'
                              : 'Your family vault is locked',
                          textAlign: TextAlign.center,
                          style: context.type.subheadSecondary,
                        ),
                      ),
                    ],
                  ),
                  TfSection(
                    topGap: 26,
                    footer: _useRecovery
                        ? 'From your printed recovery kit. Dashes and spaces '
                              'are optional.'
                        : null,
                    children: [
                      if (_useRecovery)
                        TextField(
                          controller: _recovery,
                          autofocus: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.characters,
                          maxLines: 3,
                          minLines: 2,
                          style: monoStyle(context, size: 17),
                          decoration: const InputDecoration(
                            labelText: 'Recovery key',
                          ),
                        )
                      else
                        PasswordField(
                          controller: _password,
                          autofocus: !app.settings.biometrics,
                          textInputAction: TextInputAction.go,
                          onSubmitted: (_) => _unlock(),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    child: BusyButton(label: 'Unlock', onPressed: _unlock),
                  ),
                  if (app.settings.biometrics && !_useRecovery)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: OutlinedButton.icon(
                        onPressed: _tryBiometrics,
                        icon: Icon(
                          _isApplePlatform
                              ? CupertinoIcons.viewfinder
                              : Icons.fingerprint,
                          size: 20,
                        ),
                        label: Text('Unlock with $biometric'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
