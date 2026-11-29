import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../services/recovery_kit.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// Shows the recovery key once, offers to print or save it as a PDF, and
/// checks the user copied it down before moving on.
class RecoveryKitScreen extends StatefulWidget {
  const RecoveryKitScreen({
    super.key,
    required this.firstTime,
    this.recoveryKey,
  });

  /// True right after setup; false when a new key was made in Settings.
  final bool firstTime;
  final String? recoveryKey;

  @override
  State<RecoveryKitScreen> createState() => _RecoveryKitScreenState();
}

class _RecoveryKitScreenState extends State<RecoveryKitScreen> {
  final _check = TextEditingController();
  bool _confirmed = false;

  String get _key =>
      widget.recoveryKey ?? AppScope.read(context).pendingRecoveryKey!;
  List<String> get _groups => _key.split('-');

  @override
  void dispose() {
    _check.dispose();
    super.dispose();
  }

  Future<Uint8List> _pdf() async {
    final app = AppScope.read(context);
    return buildRecoveryKitPdf(
      name: app.myName,
      vaultName: app.vault?.roster.vaultName ?? 'Joining a vault',
      recoveryKey: _key,
      created: DateTime.now(),
    );
  }

  Future<void> _print() async {
    HapticFeedback.lightImpact();
    final app = AppScope.read(context);
    final bytes = await _pdf();
    await app.whileAway(
      () => Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Twofold recovery kit',
      ),
    );
  }

  Future<void> _save() async {
    HapticFeedback.lightImpact();
    final app = AppScope.read(context);
    final bytes = await _pdf();
    await app.whileAway(
      () =>
          Printing.sharePdf(bytes: bytes, filename: 'twofold-recovery-kit.pdf'),
    );
  }

  void _verify(String value) {
    final cleaned = value.toUpperCase().replaceAll(RegExp(r'\s'), '');
    final matched = cleaned == _groups.last;
    if (matched && !_confirmed) {
      HapticFeedback.mediumImpact();
    }
    setState(() => _confirmed = matched);
  }

  void _done() {
    HapticFeedback.mediumImpact();
    if (widget.firstTime) {
      AppScope.read(context).recoveryKitSaved();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.firstTime,
        title: widget.firstTime ? const Text('Step 2 of 2') : null,
        centerTitle: widget.firstTime,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Your recovery kit',
                  style: displaySerif(context, size: 34),
                ),
                const SizedBox(height: 8),
                Text(
                  'If you ever forget your master password, this key is the only other way '
                  'into your vault on this phone. Nobody, including us, can reset it.',
                  style: TextStyle(
                    color: tf.inkSecondary,
                    fontSize: 15.5,
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 22),

                // Archival brass-trimmed certificate card (high-contrast in Light & Dark)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [tf.heroStart, tf.heroEnd],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Brand.gold.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: context.isDark ? 0.45 : 0.18,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: Stack(
                      children: [
                        const Positioned(
                          top: 0,
                          right: 0,
                          child: FoldedCornerAccent(
                            size: 28,
                            color: Brand.gold,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const TwofoldEmblem(
                                    size: 28,
                                    elevated: false,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'EMERGENCY RECOVERY KEY',
                                    style: TextStyle(
                                      color: tf.heroAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final (index, g) in _groups.indexed)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.28,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: index == _groups.length - 1
                                              ? Brand.gold.withValues(
                                                  alpha: 0.65,
                                                )
                                              : Colors.white.withValues(
                                                  alpha: 0.12,
                                                ),
                                        ),
                                      ),
                                      child: Text(
                                        g,
                                        style: monoStyle(
                                          context,
                                          size: 17,
                                          color: Brand.gold,
                                          weight: FontWeight.w700,
                                          letterSpacing: 1.6,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Keep it with property papers, in a bank locker, or with your will. Don\'t keep a screenshot on your phone.',
                                style: TextStyle(
                                  color: tf.heroMuted,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _print,
                        icon: const Icon(CupertinoIcons.printer, size: 18),
                        label: const Text('Print'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _save,
                        icon: const Icon(CupertinoIcons.doc_text, size: 18),
                        label: const Text('Save PDF'),
                      ),
                    ),
                  ],
                ),
                const SectionHeader('Check you have it'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tf.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _confirmed ? tf.ok : tf.hairline,
                      width: _confirmed ? 1.4 : 1,
                    ),
                  ),
                  child: TextField(
                    controller: _check,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    onChanged: _verify,
                    style: monoStyle(
                      context,
                      size: 17,
                      weight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Type the last group of your key',
                      suffixIcon: _confirmed
                          ? Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              color: tf.ok,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: tf.canvas,
            border: Border(top: BorderSide(color: tf.hairline)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: ResponsiveBody(
            maxWidth: 560,
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _confirmed ? _done : null,
                child: const Text('I\'ve saved my recovery kit'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
