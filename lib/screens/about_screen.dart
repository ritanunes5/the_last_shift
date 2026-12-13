import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _gold = Color(0xFFE0B34C);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF17131D),
        foregroundColor: _gold,
        title: const Text('SOBRE'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'THE LAST SHIFT',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _gold,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
                letterSpacing: 3,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Versão 1.0.0',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54),
            ),

            const SizedBox(height: 24),

            _section(
              'O JOGO',
              'The Last Shift é um jogo 2D de terror e '
                  'sobrevivência. O jogador assume o papel de '
                  'um guarda-noturno e deve sobreviver até '
                  'às 06:00, evitando os animatronics e '
                  'completando tarefas opcionais.',
            ),

            _section(
              'PROJETO ACADÉMICO',
              'Projeto desenvolvido no âmbito da unidade '
                  'curricular de Programação para Mobilidade, '
                  'da licenciatura em Desenvolvimento de '
                  'Software e Aplicações do ISCTE.\n\n'
                  'Ano letivo: 2026/2027.',
            ),

            _section(
              'TECNOLOGIAS',
              'Flutter e Dart — aplicação móvel.\n'
                  'Flame — motor de jogo 2D.\n'
                  'Supabase — autenticação, base de dados '
                  'e comunicação em tempo real.',
            ),

            _section(
              'CRÉDITOS',
              'Jogo académico independente, inspirado '
                  'em Five Nights at Freddy\'s.\n\n'
                  'Five Nights at Freddy\'s e as suas '
                  'personagens pertencem aos respetivos '
                  'titulares dos direitos.\n\n'
                  'A identificação individual das fontes '
                  'e licenças dos recursos gráficos e '
                  'sonoros encontra-se por confirmar.',
            ),

            _section(
              'INTELIGÊNCIA ARTIFICIAL',
              'Foram utilizadas ferramentas de inteligência '
                  'artificial como apoio ao desenvolvimento. '
                  'A sua utilização é descrita na '
                  'documentação do projeto.',
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: () {
                showLicensePage(
                  context: context,
                  applicationName: 'The Last Shift',
                  applicationVersion: '1.0.0',
                );
              },
              icon: const Icon(Icons.description_outlined),
              label: const Text('LICENÇAS DE SOFTWARE'),
              style: OutlinedButton.styleFrom(foregroundColor: _gold),
            ),

            const SizedBox(height: 20),

            const Text(
              'SOBREVIVE ATÉ ÀS 06:00',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white38,
                fontFamily: 'monospace',
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String content) {
    return Card(
      color: const Color(0xFF17131D),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _gold,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              content,
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
