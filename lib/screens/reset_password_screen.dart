
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_terminal.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState
    extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _passwordController =
  TextEditingController();

  final _confirmPasswordController =
  TextEditingController();

  bool _loading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          password: _passwordController.text,
        ),
      );

      if (!mounted) return;

      final authProvider = Provider.of<AuthProvider>(
        context,
        listen: false,
      );

      await authProvider.completePasswordRecovery();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF25352A),
          content: Text(
            'Palavra-passe alterada com sucesso!',
            style: TextStyle(
              color: Color(0xFF91C99B),
            ),
          ),
        ),
      );

      context.go('/login');
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF392026),
          content: Text(
            error.message,
            style: const TextStyle(
              color: authRed,
            ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF392026),
          content: Text(
            'Ocorreu um erro ao alterar '
                'a palavra-passe.',
            style: TextStyle(
              color: authRed,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthTerminal(
      formKey: _formKey,
      title: 'NOVA PALAVRA-PASSE',
      subtitle: 'REPOSIÇÃO DE CREDENCIAIS',
      icon: Icons.security_rounded,
      onBack: !_loading && context.canPop()
          ? () => context.pop()
          : null,
      children: [
        const Text(
          'Define uma nova palavra-passe para '
              'restabeleceres o acesso ao sistema.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: authCream,
            fontSize: 13,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 16),

        AuthPasswordField(
          controller: _passwordController,
          label: 'Nova palavra-passe',
          validator: (value) {
            if (value == null || value.length < 6) {
              return 'A palavra-passe deve ter '
                  'pelo menos 6 caracteres.';
            }

            return null;
          },
        ),

        const SizedBox(height: 12),

        AuthPasswordField(
          controller: _confirmPasswordController,
          label: 'Confirmar palavra-passe',
          validator: (value) {
            if (value != _passwordController.text) {
              return 'As palavras-passe '
                  'não coincidem.';
            }

            return null;
          },
        ),

        const SizedBox(height: 16),

        AuthSubmitButton(
          label: 'ALTERAR PALAVRA-PASSE',
          loading: _loading,
          onPressed: _updatePassword,
        ),
      ],
    );
  }
}
