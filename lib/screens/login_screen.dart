
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_terminal.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    await context.read<AuthProvider>().signIn(
      _emailCtrl.text.trim(),
      _passCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthTerminal(
      formKey: _formKey,
      title: 'THE LAST SHIFT',
      subtitle: 'TERMINAL DE ACESSO · TURNO NOTURNO',
      icon: Icons.badge_outlined,
      children: [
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
          value == null || value.isEmpty
              ? 'Introduz a palavra-passe'
              : null,
        ),

        AuthError(message: auth.error),

        const SizedBox(height: 16),

        AuthSubmitButton(
          label: 'INICIAR SESSÃO',
          loading: auth.loading,
          onPressed: _submit,
        ),

        const SizedBox(height: 4),

        AuthLink(
          label: 'Esqueci-me da palavra-passe',
          onPressed: auth.loading
              ? null
              : () => context.go('/forgot'),
        ),

        AuthLink(
          label: 'REGISTAR FUNCIONÁRIO',
          onPressed: auth.loading
              ? null
              : () => context.go('/register'),
        ),
      ],
    );
  }
}
