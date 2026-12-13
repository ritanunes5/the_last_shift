import 'package:flutter/material.dart';

import '../services/admin_game_service.dart';

class AdminGameSettingsScreen extends StatefulWidget {
  const AdminGameSettingsScreen({super.key});

  @override
  State<AdminGameSettingsScreen> createState() =>
      _AdminGameSettingsScreenState();
}

class _AdminGameSettingsScreenState extends State<AdminGameSettingsScreen> {
  final _service = AdminGameService();

  static const _gold = Color(0xFFE0B34C);

  double _speed = 1.0;
  double _energy = 1.0;

  bool _loading = true;
  bool _saving = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final settings = await _service.fetchSettings();

      if (!mounted) return;

      setState(() {
        _speed = settings.speedMultiplier;
        _energy = settings.energyMultiplier;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await _service.updateSettings(
        speedMultiplier: _speed,
        energyMultiplier: _energy,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuração guardada com sucesso.')),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível guardar a configuração.'),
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
        title: const Text('CONFIGURAR JOGO'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível carregar os parâmetros.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'CONFIGURAÇÃO GLOBAL',
                    style: TextStyle(
                      color: _gold,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'As alterações serão aplicadas '
                    'nas próximas partidas.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 24),

                  _buildSlider(
                    title: 'Velocidade dos animatronics',
                    value: _speed,
                    onChanged: (value) {
                      setState(() => _speed = value);
                    },
                  ),

                  const Divider(),

                  _buildSlider(
                    title: 'Consumo de energia',
                    value: _energy,
                    onChanged: (value) {
                      setState(() => _energy = value);
                    },
                  ),

                  const SizedBox(height: 24),

                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () {
                            setState(() {
                              _speed = 1.0;
                              _energy = 1.0;
                            });
                          },
                    icon: const Icon(Icons.restore),
                    label: const Text('REPOR VALORES ORIGINAIS'),
                    style: OutlinedButton.styleFrom(foregroundColor: _gold),
                  ),

                  const SizedBox(height: 12),

                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _saving ? 'A GUARDAR...' : 'GUARDAR CONFIGURAÇÃO',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSlider({
    required String title,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: _gold,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Slider(
          min: 0.5,
          max: 2.0,
          divisions: 30,
          value: value,
          activeColor: _gold,
          label: '${(value * 100).round()}%',
          onChanged: _saving ? null : onChanged,
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('50%', style: TextStyle(color: Colors.white54)),
            Text('200%', style: TextStyle(color: Colors.white54)),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
