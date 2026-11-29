import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../services/recovery_kit.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/brand_mark.dart';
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
    return TfPage(
      title: 'Your recovery kit',
      previousPageTitle: 'Settings',
      bottomPadding: 24,
      bottomBar: BottomActionBar(
        child: FilledButton(
          onPressed: _confirmed ? _done : null,
          child: const Text('I\'ve saved my recovery kit'),
        ),
      ),
      slivers: [
        SliverResponsive(
          maxWidth: 560,
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Text(
                  'If you forget your master password, this key is the only '
                  'other way into your vault. Nobody, including us, can '
                  'reset it.',
                  style: context.type.bodySecondary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: _KeyCard(groups: _groups),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _print,
                        icon: const Icon(CupertinoIcons.printer_fill, size: 19),
                        label: const Text('Print'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _save,
                        icon: const Icon(
                          CupertinoIcons.square_arrow_down,
                          size: 19,
                        ),
                        label: const Text('Save PDF'),
                      ),
                    ),
                  ],
                ),
              ),
              TfSection(
                header: 'Check you have it',
                footer:
                    'Type the last group of letters from your printed or '
                    'saved kit.',
                children: [
                  TextField(
                    controller: _check,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: _verify,
                    style: monoStyle(context, size: 18),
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
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The key itself, printed like a certificate.
class _KeyCard extends StatelessWidget {
  const _KeyCard({required this.groups});

  final List<String> groups;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Semantics(
      label:
          'Recovery key: ${groups.map((g) => g.split('').join(' ')).join(', ')}',
      excludeSemantics: true,
      child: Container(
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tf.heroStart, tf.heroEnd],
          ),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: context.isDark ? 0.45 : 0.18,
              ),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              right: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.only(topRight: Radius.circular(24)),
                child: FoldedCornerAccent(size: 28, color: Brand.gold),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const TwofoldEmblem(size: 26, elevated: false),
                      const SizedBox(width: 10),
                      Text(
                        'Recovery key',
                        style: context.type.headline.copyWith(
                          color: tf.heroAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth >= 360 ? 4 : 3;
                      const gap = 8.0;
                      final w = (c.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final g in groups)
                            Container(
                              width: w,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                g,
                                style: monoStyle(
                                  context,
                                  size: 18,
                                  color: tf.heroFg,
                                  weight: FontWeight.w700,
                                  letterSpacing: 1.6,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Keep it with your property papers, in a bank locker or '
                    'with your will. Don\'t keep a screenshot on your phone.',
                    style: context.type.footnote.copyWith(color: tf.heroMuted),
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
