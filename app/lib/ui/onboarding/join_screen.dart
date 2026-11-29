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

  Future<void> _scan() async {
    final code = await scanPairingCode(context);
    if (code == null || !mounted) return;
    if (code.vaultName == null) {
      showMessage(
        context,
        'That phone hasn\'t got a vault yet. Scan the owner\'s code from '
        'Family → Add a family member.',
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _owner = code);
  }

  Future<void> _connect() async {
    try {
      await AppScope.read(context).joinFrom(_owner!);
      HapticFeedback.heavyImpact();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final owner = _owner;
    return TfPage(
      title: 'Join your family',
      actions: [
        TfNavButton(
          icon: CupertinoIcons.lock_fill,
          label: 'Lock',
          onPressed: app.lock,
        ),
      ],
      slivers: [
        SliverResponsive(
          maxWidth: 520,
          sliver: SliverList.list(
            children: [
              const SizedBox(height: 8),
              const TwoPhones(),
              if (owner == null) ...[
                const PairingStep(
                  step: 1,
                  of: 3,
                  title: 'Let them scan you',
                  message:
                      'Be together, on the same Wi-Fi, with the phone that owns '
                      'the vault. On their phone: Family → Add a family member '
                      '→ Scan their code.',
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: MyCodeCard(caption: 'This phone\'s Twofold code'),
                ),
                const PairingStep(
                  step: 2,
                  of: 3,
                  title: 'Then scan theirs',
                  message: 'Once they\'ve added you, their phone shows its own code.',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: FilledButton.icon(
                    onPressed: _scan,
                    icon: const Icon(CupertinoIcons.qrcode_viewfinder),
                    label: const Text('Scan their code'),
                  ),
                ),
              ] else ...[
                PairingStep(
                  step: 3,
                  of: 3,
                  title: 'Do the numbers match?',
                  message:
                      'You\'re joining "${owner.vaultName}" from ${owner.name}. '
                      'Check their screen shows this same number.',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: PairNumberView(groups: app.pairNumber(owner)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: BusyButton(
                    label: 'The numbers match – join',
                    onPressed: _connect,
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _owner = null),
                    child: const Text('Scan again'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                  child: Text(
                    'If they don\'t match, stop: you may be pairing with the '
                    'wrong phone.',
                    textAlign: TextAlign.center,
                    style: context.type.footnoteSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
