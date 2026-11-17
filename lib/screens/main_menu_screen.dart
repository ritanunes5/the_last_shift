import 'package:flutter/material.dart';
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('The Last Shift',
                    style:
                    TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Text('Olá, ${profile?.username ?? '...'}'),
                Text('Perfil: ${profile?.role ?? '...'}'),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.read<AuthProvider>().signOut(),
                  child: const Text('Terminar sessão'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}