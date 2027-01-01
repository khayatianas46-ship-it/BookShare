import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

/// Connexion et création de compte.
class AuthForm extends StatefulWidget {
  const AuthForm({super.key});

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _login = true;
  bool _hidden = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _checkEmail(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '')
          ? null
          : tr('Entre une adresse e-mail valide.');

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    await runAction(context, action, success: success);
    if (mounted) setState(() => _busy = false);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final service = context.read<AppAuthProvider>().service;
    final email = _email.text.trim();
    if (_login) {
      _run(() => service.signIn(email, _password.text),
          tr('Connexion réussie !'));
    } else {
      _run(
        () => service.register(_name.text.trim(), email, _password.text),
        tr('Compte créé ! Tu peux demander ton adhésion.'),
      );
    }
  }

  void _reset() {
    if (_checkEmail(_email.text) != null) {
      showMessage(context, tr('Entre d’abord ton adresse e-mail.'));
      return;
    }
    final service = context.read<AppAuthProvider>().service;
    _run(
      () => service.resetPassword(_email.text.trim()),
      tr('E-mail de réinitialisation envoyé.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<AppAuthProvider>().service;
    const gap = SizedBox(height: 14);
    return Form(
      key: _formKey,
      child: CenteredList(
        maxWidth: 460,
        children: [
          PageHeader(
            title: _login ? tr('Connexion') : tr('Créer un compte'),
            subtitle: tr('Retrouve ton espace lecteur BookShare.'),
          ),
          if (!_login) ...[
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr('Nom et prénom'),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              validator: requiredField,
            ),
            gap,
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: tr('Adresse e-mail'),
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            validator: _checkEmail,
          ),
          gap,
          TextFormField(
            controller: _password,
            obscureText: _hidden,
            decoration: InputDecoration(
              labelText: tr('Mot de passe'),
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _hidden ? tr('Afficher') : tr('Masquer'),
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => (value?.length ?? 0) < 6
                ? tr('Utilise au moins 6 caractères.')
                : null,
          ),
          if (!_login) ...[
            gap,
            TextFormField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: tr('Confirmer le mot de passe'),
                prefixIcon: const Icon(Icons.lock_reset_rounded),
              ),
              validator: (value) => value == _password.text
                  ? null
                  : tr('Les mots de passe ne correspondent pas.'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_login ? tr('Se connecter') : tr('Créer mon compte')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () =>
                    _run(service.signInWithGoogle, tr('Connexion réussie !')),
            icon: const Icon(Icons.account_circle_outlined),
            label: Text(tr('Continuer avec Google')),
          ),
          if (_login)
            TextButton(
              onPressed: _busy ? null : _reset,
              child: Text(tr('Mot de passe oublié ?')),
            ),
          TextButton(
            onPressed: () => setState(() => _login = !_login),
            child: Text(
              _login
                  ? tr('Pas encore de compte ? Inscris-toi')
                  : tr('Déjà un compte ? Connecte-toi'),
            ),
          ),
        ],
      ),
    );
  }
}
