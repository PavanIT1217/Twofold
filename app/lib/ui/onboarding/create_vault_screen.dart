import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';

/// Sets up this phone: the user's name and master password, and (when not
/// joining) a name for the new vault.
class CreateVaultScreen extends StatefulWidget {
  const CreateVaultScreen({super.key, required this.joining});

  final bool joining;

  @override
  State<CreateVaultScreen> createState() => _CreateVaultScreenState();
}

class _CreateVaultScreenState extends State<CreateVaultScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _vaultName = TextEditingController(text: 'Our vault');
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _vaultName, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.read(context);
    final navigator = Navigator.of(context);
    try {
      if (widget.joining) {
        await app.startJoining(name: _name.text, password: _password.text);
      } else {
        await app.createVault(
          name: _name.text,
          vaultName: _vaultName.text,
          password: _password.text,
        );
      }
      navigator.popUntil((r) => r.isFirst);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.joining ? 'Step 1 of 2' : 'Step 1 of 2'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 560,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
              children: [
                Text(
                  widget.joining ? 'Join your family' : 'Create your vault',
                  style: displaySerif(context, size: 34),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.joining
                      ? 'First, set up this phone. Then you\'ll pair with the phone that owns the vault.'
                      : 'You\'ll be its owner. You can add your partner and family once it\'s set up.',
                  style: TextStyle(
                    color: tf.inkSecondary,
                    fontSize: 15.5,
                    height: 1.45,
                  ),
                ),
                const SectionHeader('Identity'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tf.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: tf.hairline),
                    boxShadow: [
                      BoxShadow(
                        color: tf.shadow,
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                          helperText: 'Shown to your family, e.g. "Ravi" or "Ravi\'s phone"',
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                      ),
                      if (!widget.joining) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _vaultName,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Vault name',
                          ),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                        ),
                      ],
                    ],
                  ),
                ),
                const SectionHeader('Master passphrase'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tf.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: tf.hairline),
                    boxShadow: [
                      BoxShadow(
                        color: tf.shadow,
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PasswordField(
                        controller: _password,
                        validator: validateNewPassword,
                        helper:
                            'This password protects the vault on this phone. We can\'t reset it, '
                            'so you\'ll get a printable recovery kit next.',
                      ),
                      PasswordStrengthBar(controller: _password),
                      const SizedBox(height: 16),
                      PasswordField(
                        controller: _confirm,
                        label: 'Repeat master password',
                        validator: (v) => v != _password.text
                            ? 'The passwords don\'t match'
                            : null,
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: tf.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(CupertinoIcons.sparkles, size: 16, color: tf.gold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tip: Four random memorable words (like "mango bridge river lantern") are easy to type and nearly impossible to guess.',
                          style: TextStyle(
                            color: tf.inkPrimary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                BusyButton(
                  label: widget.joining ? 'Set up this phone' : 'Create vault',
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
