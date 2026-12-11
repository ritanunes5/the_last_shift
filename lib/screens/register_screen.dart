
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_terminal.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState
    extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pass2Ctrl = TextEditingController();

  @override
  void dispose() {
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await context.read<AuthProvider>().signUp(
      _emailCtrl.text.trim(),
      _passCtrl.text,
      _userCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthTerminal(
      formKey: _formKey,
      title: 'NOVO FUNCIONÁRIO',
      subtitle: 'REGISTO DE ACESSO · TURNO NOTURNO',
      icon: Icons.person_add_alt_1_rounded,
      children: [
        TextFormField(
          controller: _userCtrl,
          cursorColor: authGold,
          style: authFieldStyle,
          decoration: authDecoration(
            'Nome de utilizador',
            Icons.person_outline_rounded,
          ),
          validator: (value) =>
          value == null ||
              value.trim().length < 3
              ? 'Mínimo 3 caracteres'
              : null,
        ),

        const SizedBox(height: 12),

        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          cursorColor: authGold,
          style: authFieldStyle,
          decoration: authDecoration(
            'Email',
            Icons.mail_outline_rounded,
          ),
          validator: authEmailValidator,
        ),

        const SizedBox(height: 12),

        AuthPasswordField(
          controller: _passCtrl,
          label: 'Palavra-passe',
          validator: (value) =>
          value == null || value.length < 6
              ? 'Mínimo 6 caracteres'
              : null,
        ),

        const SizedBox(height: 12),

        AuthPasswordField(
          controller: _pass2Ctrl,
          label: 'Repetir palavra-passe',
          validator: (value) =>
          value != _passCtrl.text
              ? 'As palavras-passe não coincidem'
              : null,
        ),

        AuthError(message: auth.error),

        const SizedBox(height: 16),

        AuthSubmitButton(
          label: 'CRIAR REGISTO',
          loading: auth.loading,
          onPressed: _submit,
        ),

        AuthLink(
          label: 'Já tenho conta',
          onPressed: auth.loading
              ? null
              : () => context.go('/login'),
        ),
      ],
    );
  }
}
