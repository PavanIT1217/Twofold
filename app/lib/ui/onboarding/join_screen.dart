import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../sync/pairing.dart';
import '../app_scope.dart';
import '../family/pairing_widgets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// A set-up phone that hasn't got the vault yet: pair with the owner's
/// phone in two scans, then fetch the vault over Wi-Fi.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  PairingCode? _owner;
  bool _connecting = false;

  Future<void> _scan() async {
    final code = await scanPairingCode(context);
    if (code == null || !mounted) return;
    if (code.vaultName == null) {
      showMessage(
        context,
        'That phone hasn\'t got a vault yet. Scan the owner\'s code from Family → Add member.',
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _owner = code);
  }

  Future<void> _connect() async {
    HapticFeedback.mediumImpact();
    setState(() => _connecting = true);
    try {
      await AppScope.read(context).joinFrom(_owner!);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final owner = _owner;
    return Scaffold(
      appBar: AppBar(
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleActionButton(
              tooltip: 'Lock',
              icon: CupertinoIcons.lock_fill,
              onPressed: app.lock,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 560,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            children: [
              Text(
                'Pair with your family',
                style: displaySerif(context, size: 32),
              ),
              const SizedBox(height: 8),
              Text(
                'Be together, on the same Wi-Fi, with the phone that owns the vault.',
                style: TextStyle(
                  color: tf.inkSecondary,
                  fontSize: 15,
                  height: 1.48,
                ),
              ),
              const SectionHeader('Step 1 · They scan you'),
              Text(
                'On their phone: Family → Add member → Scan. Point it at this code.',
                style: TextStyle(color: tf.inkSecondary, fontSize: 14),
              ),
              const SizedBox(height: 14),
              const MyCodeCard(caption: 'This phone\'s Twofold code'),
              const SectionHeader('Step 2 · You scan them'),
              if (owner == null) ...[
                Text(
                  'Once they\'ve added you, their phone shows its own code. Scan it here.',
                  style: TextStyle(color: tf.inkSecondary, fontSize: 14),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _scan,
                  icon: const Icon(CupertinoIcons.qrcode_viewfinder, size: 20),
                  label: const Text('Scan their code'),
                ),
              ] else ...[
                Text(
                  'Joining "${owner.vaultName}" from ${owner.name}. Check this number matches the one on their screen:',
                  style: TextStyle(color: tf.inkSecondary, fontSize: 14.5),
                ),
                const SizedBox(height: 14),
                PairNumberView(groups: app.pairNumber(owner)),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _connecting ? null : _connect,
                  icon: _connecting
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: tf.accentFg,
                          ),
                        )
                      : const Icon(CupertinoIcons.wifi, size: 19),
                  label: Text(
                    _connecting
                        ? 'Fetching the vault…'
                        : 'The numbers match – join',
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => setState(() => _owner = null),
                  child: const Text('Scan again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
