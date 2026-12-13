import 'package:flutter/material.dart';

import '../game/admin_test_config.dart';
import '../game/game_balance_settings.dart';
import '../services/admin_game_service.dart';
import 'game_screen.dart';

class ConfiguredGameScreen extends StatefulWidget {
  final String characterAsset;
  final int nightId;
  final int nightNumber;
  final AdminTestConfig? testConfig;

  const ConfiguredGameScreen({
    super.key,
    required this.characterAsset,
    this.nightId = 1,
    this.nightNumber = 1,
    this.testConfig,
  });

  @override
  State<ConfiguredGameScreen> createState() => _ConfiguredGameScreenState();
}

class _ConfiguredGameScreenState extends State<ConfiguredGameScreen> {
  final _service = AdminGameService();

  late Future<GameBalanceSettings> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchSettings();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<GameBalanceSettings>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF09070D),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            backgroundColor: const Color(0xFF09070D),
            body: SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Não foi possível carregar a '
                      'configuração do jogo.\n'
                      'Verifica a ligação à Internet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _future = _service.fetchSettings();
                        });
                      },
                      child: const Text('Tentar novamente'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.maybePop(context),
                      child: const Text('Voltar'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return GameScreen(
          characterAsset: widget.characterAsset,
          nightId: widget.nightId,
          nightNumber: widget.nightNumber,
          testConfig: widget.testConfig,
          balanceSettings: snapshot.data!,
        );
      },
    );
  }
}
