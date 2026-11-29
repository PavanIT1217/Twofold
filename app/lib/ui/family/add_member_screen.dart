import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../sync/pairing.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'pairing_widgets.dart';

/// Owner side of pairing: scan the new phone, compare numbers, choose a
/// role, then let the new phone scan this one.
class AddMemberScreen extends StatefulWidget {
  const AddMemberScreen({super.key});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  PairingCode? _scanned;
  Role _role = Role.editor;
  bool _added = false;

  Future<void> _scan() async {
    final code = await scanPairingCode(context);
    if (code == null || !mounted) return;
    final app = AppScope.read(context);
    if (code.memberId == app.memberId) {
      showMessage(context, 'That\'s this phone\'s own code.');
      return;
    }
    if (code.vaultName != null) {
      showMessage(
        context,
        'That phone already has a vault. On the new phone, choose "Join my '
        'family\'s vault".',
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _scanned = code);
  }

  Future<void> _add() async {
    try {
      await AppScope.read(context).addMember(_scanned!, _role);
      HapticFeedback.heavyImpact();
      setState(() => _added = true);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scanned = _scanned;
    final step = scanned == null
        ? 1
        : _added
        ? 3
        : 2;
    return TfPage(
      title: 'Add a family member',
      largeTitle: false,
      leading: _added
          ? null
          : TfNavTextButton(
              label: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
      actions: [
        if (_added)
          TfNavTextButton(
            label: 'Done',
            bold: true,
            onPressed: () => Navigator.pop(context),
          ),
      ],
      slivers: [
        SliverResponsive(
          maxWidth: 520,
          sliver: SliverList.list(
            children: [
              const SizedBox(height: 16),
              TwoPhones(joined: _added),
              ...switch (step) {
                1 => [
                  const PairingStep(
                    step: 1,
                    of: 3,
                    title: 'Scan their phone',
                    message:
                        'Be together, on the same Wi-Fi. On their phone, '
                        'install Twofold and choose "Join my family\'s vault". '
                        'It shows a code.',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: FilledButton.icon(
                      onPressed: _scan,
                      icon: const Icon(CupertinoIcons.qrcode_viewfinder),
                      label: const Text('Scan their code'),
                    ),
                  ),
                ],
                2 => [
                  PairingStep(
                    step: 2,
                    of: 3,
                    title: 'Do the numbers match?',
                    message:
                        'Ask ${scanned!.name} to read the pair number on '
                        'their screen once they scan you. It should be this:',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    child: PairNumberView(groups: app.pairNumber(scanned)),
                  ),
                  TfSection(
                    header: 'What ${scanned.name} can do',
                    footer: _role.description,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: CupertinoSlidingSegmentedControl<Role>(
                          groupValue: _role,
                          onValueChanged: (r) {
                            if (r == null) return;
                            HapticFeedback.selectionClick();
                            setState(() => _role = r);
                          },
                          children: {
                            for (final r in Role.values)
                              r: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Text(r.label),
                              ),
                          },
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: BusyButton(
                      label: 'Add ${scanned.name}',
                      onPressed: _add,
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _scanned = null),
                      child: const Text('Scan again'),
                    ),
                  ),
                ],
                _ => [
                  PairingStep(
                    step: 3,
                    of: 3,
                    title: '${scanned!.name} is in',
                    message:
                        'Now let them scan this phone: on their phone, tap '
                        '"Scan their code". Keep this screen open until '
                        'they\'re in.',
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: MyCodeCard(caption: 'This phone\'s Twofold code'),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: PairNumberView(groups: app.pairNumber(scanned)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                    child: Text(
                      'Both phones should show this same number.',
                      textAlign: TextAlign.center,
                      style: context.type.footnoteSecondary,
                    ),
                  ),
                ],
              },
            ],
          ),
        ),
      ],
    );
  }
}
