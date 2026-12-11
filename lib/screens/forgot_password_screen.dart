
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_terminal.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await context
        .read<AuthProvider>()
        .resetPassword(
      _emailCtrl.text.trim(),
    );

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF25352A),
          content: Text(
            'Se o email existir, vais receber um link.',
            style: TextStyle(
              color: Color(0xFF91C99B),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthTerminal(
      formKey: _formKey,
      title: 'RECUPERAR ACESSO',
      subtitle: 'PROTOCOLO DE RECUPERAÇÃO',
      icon: Icons.lock_reset_rounded,
      children: [
        const Text(
          'Introduz o email associado ao teu registo '
              'de funcionário para recuperares a '
              'palavra-passe.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: authCream,
            fontSize: 13,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          cursorColor: authGold,
          style: authFieldStyle,
          decoration: authDecoration(
            'Email',
            Icons.mail_outline_rounded,
          ),
          validator: (value) =>
          value == null || !value.contains('@')
              ? 'Email inválido'
              : null,
        ),

        AuthError(message: auth.error),

        const SizedBox(height: 16),

        AuthSubmitButton(
          label: 'ENVIAR LINK DE RECUPERAÇÃO',
          loading: auth.loading,
          onPressed: _submit,
        ),

        AuthLink(
          label: 'Voltar ao login',
          onPressed: auth.loading
              ? null
              : () => context.go('/login'),
        ),
      ],
    );
  }
}