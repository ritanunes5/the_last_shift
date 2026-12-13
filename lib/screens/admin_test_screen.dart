import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../game/animatronic.dart';
import '../game/admin_test_config.dart';

class AdminTestScreen extends StatefulWidget {
  const AdminTestScreen({super.key});

  @override
  State<AdminTestScreen> createState() => _AdminTestScreenState();
}

class _AdminTestScreenState extends State<AdminTestScreen> {
  static const Color _gold = Color(0xFFE0B34C);

  int _nightNumber = 3;
  int _selectedGuard = 1;

  final Set<AnimatronicType> _activeAnimatronics = {AnimatronicType.freddy};

  bool _invulnerable = true;
  bool _fastActivation = true;
  bool _infiniteEnergy = false;
  bool _unlimitedTime = false;
  bool _debugLogs = true;

  void _startTest() {
    final config = AdminTestConfig(
      nightNumber: _nightNumber,
      characterAsset: 'assets/images/characters/guarda_$_selectedGuard.png',
      activeAnimatronics: _activeAnimatronics,
      invulnerable: _invulnerable,
      fastActivation: _fastActivation,
      infiniteEnergy: _infiniteEnergy,
      unlimitedTime: _unlimitedTime,
      debugLogs: _debugLogs,
    );

    context.push('/admin/test/game', extra: config);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF17131D),
        foregroundColor: _gold,
        title: const Text('MODO DE TESTE'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'MODO EXCLUSIVO PARA ADMINISTRADORES',
              style: TextStyle(
                color: _gold,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Configura uma partida para testar as '
              'mecânicas do jogo.',
              style: TextStyle(color: Colors.white70),
            ),

            const SizedBox(height: 20),

            _sectionTitle('SELECIONAR NOITE'),

            const SizedBox(height: 10),

            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('Noite 1')),
                ButtonSegment(value: 2, label: Text('Noite 2')),
                ButtonSegment(value: 3, label: Text('Noite 3')),
              ],
              selected: {_nightNumber},
              onSelectionChanged: (selection) {
                setState(() {
                  _nightNumber = selection.first;
                });
              },
            ),

            const SizedBox(height: 20),
            const Divider(),

            _sectionTitle('SELECIONAR GUARDA'),

            const SizedBox(height: 10),

            Row(
              children: [
                for (int i = 1; i <= 4; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedGuard = i;
                        });
                      },
                      child: Container(
                        height: 110,
                        margin: const EdgeInsets.all(4),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF17131D),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _selectedGuard == i ? _gold : Colors.white24,
                            width: _selectedGuard == i ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Image.asset(
                                'assets/images/characters/guarda_$i.png',
                                filterQuality: FilterQuality.none,
                                fit: BoxFit.contain,
                              ),
                            ),
                            Text(
                              'GUARDA $i',
                              style: TextStyle(
                                color: _selectedGuard == i
                                    ? _gold
                                    : Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),

            _sectionTitle('ANIMATRONICS ATIVOS'),

            for (final type in AnimatronicType.values)
              CheckboxListTile(
                activeColor: _gold,
                title: Text(
                  type.name.toUpperCase(),
                  style: const TextStyle(color: Colors.white),
                ),
                value: _activeAnimatronics.contains(type),
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _activeAnimatronics.add(type);
                    } else {
                      _activeAnimatronics.remove(type);
                    }
                  });
                },
              ),

            const Divider(),

            _sectionTitle('OPÇÕES DE TESTE'),

            _buildSwitch(
              title: 'Invulnerabilidade',
              subtitle: 'O jogador não pode morrer.',
              value: _invulnerable,
              onChanged: (value) {
                setState(() => _invulnerable = value);
              },
            ),

            _buildSwitch(
              title: 'Ativação rápida',
              subtitle: 'Os animatronics são ativados após 10 segundos.',
              value: _fastActivation,
              onChanged: (value) {
                setState(() => _fastActivation = value);
              },
            ),

            _buildSwitch(
              title: 'Energia infinita',
              subtitle: 'A energia não diminui.',
              value: _infiniteEnergy,
              onChanged: (value) {
                setState(() => _infiniteEnergy = value);
              },
            ),

            _buildSwitch(
              title: 'Tempo ilimitado',
              subtitle: 'A partida continua depois das 06:00.',
              value: _unlimitedTime,
              onChanged: (value) {
                setState(() => _unlimitedTime = value);
              },
            ),

            _buildSwitch(
              title: 'Informação de diagnóstico',
              subtitle: 'Apresenta informações no terminal.',
              value: _debugLogs,
              onChanged: (value) {
                setState(() => _debugLogs = value);
              },
            ),

            const Divider(),
            const SizedBox(height: 10),

            const Text(
              'As partidas de teste não afetam '
              'as pontuações, o ranking ou a progressão.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),

            const SizedBox(height: 16),

            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _startTest,
                icon: const Icon(Icons.science_outlined),
                label: const Text('INICIAR TESTE'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _gold,
                  side: const BorderSide(color: _gold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(color: _gold, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildSwitch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      activeThumbColor: _gold,
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54)),
      value: value,
      onChanged: onChanged,
    );
  }
}
