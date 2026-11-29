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
        'That phone already has a vault. On the new phone, choose "Join my family\'s vault".',
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _scanned = code);
  }

  Future<void> _add() async {
    try {
      await AppScope.read(context).addMember(_scanned!, _role);
      HapticFeedback.mediumImpact();
      setState(() => _added = true);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final scanned = _scanned;
    return Scaffold(
      appBar: AppBar(title: const Text('Add a family member')),
      body: ResponsiveBody(
        maxWidth: 560,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 44),
          children: [
            Text('Pair in person', style: displaySerif(context, size: 32)),
            const SizedBox(height: 8),
            Text(
              'Be together, on the same Wi-Fi. On their phone, install Twofold and choose '
              '"Join my family\'s vault". It will show a code.',
              style: TextStyle(
                color: tf.inkSecondary,
                fontSize: 15,
                height: 1.48,
              ),
            ),
            const SectionHeader('Step 1 · Scan their phone'),
            if (scanned == null)
              FilledButton.icon(
                onPressed: _scan,
                icon: const Icon(CupertinoIcons.qrcode_viewfinder, size: 20),
                label: const Text('Scan their code'),
              )
            else if (!_added) ...[
              Text(
                'Adding ${scanned.name}. Check this number matches the one on their screen once they scan you:',
                style: TextStyle(color: tf.inkSecondary, fontSize: 14.5),
              ),
              const SizedBox(height: 14),
              PairNumberView(groups: app.pairNumber(scanned)),
              const SectionHeader('Their role'),
              InsetGroup(
                dividerIndent: 16,
                children: [
                  RadioGroup<Role>(
                    groupValue: _role,
                    onChanged: (r) {
                      HapticFeedback.selectionClick();
                      setState(() => _role = r!);
                    },
                    child: Column(
                      children: [
                        for (final role in Role.values)
                          RadioListTile<Role>(
                            value: role,
                            title: Text(role.label),
                            subtitle: Text(role.description),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(onPressed: _add, child: Text('Add ${scanned.name}')),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() => _scanned = null),
                child: const Text('Scan again'),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tf.okSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tf.ok.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: tf.ok,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${scanned.name} added as ${_role.label.toLowerCase()}',
                        style: TextStyle(
                          color: tf.inkPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SectionHeader('Step 2 · They scan you'),
              Text(
                'On their phone, tap "Scan their code" and point it here. Keep this screen open until they\'re in.',
                style: TextStyle(
                  color: tf.inkSecondary,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              const MyCodeCard(caption: 'This phone\'s Twofold code'),
              const SizedBox(height: 14),
              PairNumberView(groups: app.pairNumber(scanned)),
              const SizedBox(height: 10),
              Text(
                'Both phones should show this same number.',
                textAlign: TextAlign.center,
                style: TextStyle(color: tf.inkSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
