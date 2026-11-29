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
    final joining = widget.joining;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: TfPage(
          title: joining ? 'Set up this phone' : 'Create your vault',
          previousPageTitle: 'Welcome',
          slivers: [
            SliverResponsive(
              maxWidth: 560,
              sliver: SliverList.list(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: Text(
                      joining
                          ? 'First, set up this phone. Then you\'ll pair it '
                                'with the phone that owns the vault.'
                          : 'You\'ll be its owner. Add your partner and '
                                'family once it\'s set up.',
                      style: context.type.bodySecondary,
                    ),
                  ),
                  TfSection(
                    header: 'About you',
                    footer:
                        'Your family sees this name, e.g. "Ravi" or '
                        '"Ravi\'s iPad".',
                    children: [
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.givenName],
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                      ),
                    ],
                  ),
                  if (!joining)
                    TfSection(
                      header: 'Vault',
                      children: [
                        TextFormField(
                          controller: _vaultName,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Vault name',
                          ),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                        ),
                      ],
                    ),
                  TfSection(
                    header: 'Master password',
                    footer:
                        'This password opens the vault on this phone. Nobody '
                        'can reset it, so you\'ll print a recovery kit next. '
                        'Four random words, like "mango bridge river '
                        'lantern", are easy to type and hard to guess.',
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          children: [
                            PasswordField(
                              controller: _password,
                              validator: validateNewPassword,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.next,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: PasswordStrengthBar(controller: _password),
                            ),
                          ],
                        ),
                      ),
                      PasswordField(
                        controller: _confirm,
                        label: 'Repeat master password',
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) => v != _password.text
                            ? 'The passwords don\'t match'
                            : null,
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                    child: BusyButton(
                      label: joining ? 'Set up this phone' : 'Create vault',
                      onPressed: _submit,
                    ),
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
