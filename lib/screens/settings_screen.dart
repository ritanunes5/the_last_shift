import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/menu_audio_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _gold = Color(0xFFE0B34C);

  bool _saving = false;

  Future<void> _changeSound(bool enabled) async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await MenuAudioService.saveMutedPreference(!enabled);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível guardar a preferência.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF17131D),
        foregroundColor: _gold,
        title: const Text('DEFINIÇÕES'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'ÁUDIO',
              style: TextStyle(
                color: _gold,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Card(
              color: const Color(0xFF17131D),
              child: ValueListenableBuilder<bool>(
                valueListenable: MenuAudioService.mutedListenable,
                builder: (context, muted, child) {
                  return SwitchListTile(
                    secondary: Icon(
                      muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: _gold,
                    ),
                    title: const Text('Música e efeitos sonoros'),
                    subtitle: Text(muted ? 'Som desativado' : 'Som ativado'),
                    value: !muted,
                    activeThumbColor: _gold,
                    onChanged: _saving ? null : _changeSound,
                  );
                },
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'A preferência é guardada neste dispositivo.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),

            const SizedBox(height: 28),

            const Text(
              'INFORMAÇÕES',
              style: TextStyle(
                color: _gold,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Card(
              color: const Color(0xFF17131D),
              child: ListTile(
                leading: const Icon(Icons.info_outline, color: _gold),
                title: const Text('Sobre o The Last Shift'),
                subtitle: const Text('Informações, créditos e licenças'),
                trailing: const Icon(Icons.chevron_right, color: _gold),
                onTap: () => context.push('/about'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
