import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/pizzeria_background.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    return Scaffold(
      body: PizzeriaBackground(
        child: SafeArea(
          child: Center(
            child: SizedBox(
              width: 260,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'The Last Shift',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Olá, ${profile?.username ?? '...'}'),
                  const SizedBox(height: 24),
                  _MenuButton(
                    label: 'JOGAR',
                    onTap: () => context.push('/select-character'),
                  ),
                  _MenuButton(
                    label: 'Perfil',
                    onTap: () => context.push('/profile'),
                  ),
                  _MenuButton(
                    label: 'Ranking',
                    onTap: () => context.push('/ranking'),
                  ),
                  if (auth.isAdmin)
                    _MenuButton(
                      label: 'Administração',
                      onTap: () => context.push('/admin'),
                    ),
                  _MenuButton(
                    label: 'Terminar sessão',
                    onTap: () => context.read<AuthProvider>().signOut(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MenuButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onTap,
          child: Text(label),
        ),
      ),
    );
  }
}
