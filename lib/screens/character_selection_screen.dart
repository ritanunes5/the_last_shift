
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/menu_audio_service.dart';

class CharacterSelectionScreen extends StatefulWidget {
  const CharacterSelectionScreen({super.key});

  @override
  State<CharacterSelectionScreen> createState() =>
      _CharacterSelectionScreenState();
}

class _CharacterSelectionScreenState
    extends State<CharacterSelectionScreen>
    with WidgetsBindingObserver {
  static const Color _gold = Color(0xFFE0B34C);
  static const Color _cream = Color(0xFFE4D9C5);
  static const Color _muted = Color(0xFF9C8EA3);

  static const MethodChannel _immersiveChannel =
  MethodChannel('the_last_shift/immersive');

  int? selectedCharacter;

  final MenuAudioService _audio = MenuAudioService(
    ambienceEnabled: false,
  );

  bool _openingGame = false;
  bool _immersiveRequested = false;

  final List<String> characters = [
    'assets/images/characters/guarda_1.png',
    'assets/images/characters/guarda_2.png',
    'assets/images/characters/guarda_3.png',
    'assets/images/characters/guarda_4.png',
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _restoreImmersiveMode();
  }

  void _restoreImmersiveMode() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openingGame) return;

      if (ModalRoute.of(context)?.isCurrent == false) {
        unawaited(_audio.suspend());
        return;
      }

      final lifecycle =
          WidgetsBinding.instance.lifecycleState;

      if (lifecycle != null &&
          lifecycle != AppLifecycleState.resumed) {
        unawaited(_audio.suspend());
        return;
      }

      unawaited(_setImmersiveMode(true));
      unawaited(_audio.setActive(true));
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
    if (state == AppLifecycleState.resumed) {
      _restoreImmersiveMode();
    } else {
      unawaited(_audio.suspend());
    }
  }

  Future<void> _setImmersiveMode(bool enabled) async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    _immersiveRequested = enabled;

    try {
      await _immersiveChannel.invokeMethod<void>(
        enabled
            ? 'enableImmersive'
            : 'disableImmersive',
      );
    } on PlatformException catch (error) {
      debugPrint(
        'Erro no modo imersivo: ${error.message}',
      );
    } on MissingPluginException catch (error) {
      debugPrint(
        'Canal imersivo indisponível: $error',
      );
    }
  }

  void _selectCharacter(int index) {
    if (_openingGame) return;

    if (selectedCharacter != index) {
      unawaited(_audio.playClick());
    }

    setState(() {
      selectedCharacter = index;
    });
  }

  Future<void> _startGame() async {
    final index = selectedCharacter;

    if (index == null || _openingGame) return;

    setState(() {
      _openingGame = true;
    });

    try {
      await _audio.playStart();
      await _audio.setActive(false);

      if (!mounted) return;

      await _setImmersiveMode(false);

      if (!mounted) return;

      final lifecycle =
          WidgetsBinding.instance.lifecycleState;

      if (lifecycle != null &&
          lifecycle != AppLifecycleState.resumed) {
        return;
      }

      await context.push<void>(
        '/game',
        extra: characters[index],
      );
    } finally {
      if (mounted) {
        setState(() {
          _openingGame = false;
        });

        _restoreImmersiveMode();
      }
    }
  }

  Future<void> _returnToMenu() async {
    if (_openingGame) return;

    setState(() {
      _openingGame = true;
    });

    try {
      if (!_audio.isMuted) {
        await _audio.playClick();

        await Future<void>.delayed(
          const Duration(milliseconds: 200),
        );
      }

      await _audio.suspend();

      if (!mounted ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/menu');
      }
    } finally {
      if (mounted) {
        setState(() {
          _openingGame = false;
        });

        _restoreImmersiveMode();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    unawaited(_audio.dispose());

    if (_immersiveRequested) {
      unawaited(_setImmersiveMode(false));
    }

    super.dispose();
  }

  Widget _buildHeader(bool compact) {
    return Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            onPressed:
            _openingGame ? null : _returnToMenu,
            tooltip: 'Regressar ao menu',
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _gold,
            ),
          ),
        ),

        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'FUNCIONÁRIOS · TURNO NOTURNO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                  fontSize: compact ? 9 : 11,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 4),

              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'ESCOLHE O TEU GUARDA',
                  style: TextStyle(
                    color: _cream,
                    fontSize: compact ? 21 : 29,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    shadows: const [
                      Shadow(
                        color: Colors.black,
                        offset: Offset(2, 2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 3),

              Text(
                'Quem vai sobreviver até às 06:00?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: compact ? 10 : 13,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 44),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 1,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Color(0xFF8A703D),
            _gold,
            Color(0xFF8A703D),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterCard(
      int index,
      bool compact,
      ) {
    final isSelected = selectedCharacter == index;

    final animationDuration =
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: true,
      selected: isSelected,
      child: AnimatedContainer(
        duration: animationDuration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isSelected
                ? const [
              Color(0xFF393020),
              Color(0xFF17131B),
            ]
                : const [
              Color(0xEE241D2A),
              Color(0xF5100D15),
            ],
          ),

          borderRadius: BorderRadius.circular(4),

          border: Border.all(
            color: isSelected
                ? _gold
                : const Color(0xFF514657),
            width: 2,
          ),

          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? _gold.withValues(alpha: 0.20)
                  : Colors.black54,
              blurRadius: isSelected ? 15 : 6,
              spreadRadius: isSelected ? 1 : 0,
            ),
          ],
        ),

        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: _openingGame
                ? null
                : () => _selectCharacter(index),

            child: Padding(
              padding: EdgeInsets.all(
                compact ? 6 : 12,
              ),

              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ID-00${index + 1}',
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? _gold
                                : _muted,
                            fontSize: compact ? 9 : 11,
                            fontFamily: 'monospace',
                            letterSpacing: 1,
                          ),
                        ),
                      ),

                      Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        size: compact ? 15 : 19,
                        color: isSelected
                            ? _gold
                            : Colors.white24,
                      ),
                    ],
                  ),

                  const SizedBox(height: 3),

                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        AnimatedContainer(
                          duration: animationDuration,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              radius: 0.75,
                              colors: [
                                isSelected
                                    ? const Color(
                                  0x35E0B34C,
                                )
                                    : const Color(
                                  0x205B4868,
                                ),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.all(
                            compact ? 3 : 8,
                          ),
                          child: AnimatedScale(
                            scale:
                            isSelected ? 1.04 : 1.0,
                            duration: animationDuration,
                            curve: Curves.easeOut,
                            child: Image.asset(
                              characters[index],
                              fit: BoxFit.contain,
                              filterQuality:
                              FilterQuality.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'GUARDA ${index + 1}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? _gold : _cream,
                      fontSize: compact ? 12 : 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 4),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isSelected
                          ? 'SELECIONADO'
                          : 'DISPONÍVEL',
                      style: TextStyle(
                        color: isSelected
                            ? _gold
                            : _muted,
                        fontSize: compact ? 8 : 10,
                        fontFamily: 'monospace',
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCharacterRow(
      List<int> indices,
      bool compact,
      ) {
    return Row(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < indices.length; i++) ...[
          if (i > 0)
            SizedBox(width: compact ? 8 : 14),

          Expanded(
            child: _buildCharacterCard(
              indices[i],
              compact,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCharacters(
      bool compact,
      bool landscape,
      ) {
    if (landscape) {
      return _buildCharacterRow(
        [0, 1, 2, 3],
        compact,
      );
    }

    return Column(
      children: [
        Expanded(
          child: _buildCharacterRow(
            [0, 1],
            compact,
          ),
        ),

        SizedBox(height: compact ? 8 : 14),

        Expanded(
          child: _buildCharacterRow(
            [2, 3],
            compact,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(bool compact) {
    final hasSelection = selectedCharacter != null;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'FUNCIONÁRIO SELECIONADO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _muted,
                  fontSize: compact ? 8 : 10,
                  fontFamily: 'monospace',
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                hasSelection
                    ? 'GUARDA 0${selectedCharacter! + 1}'
                    : 'Nenhum guarda selecionado',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasSelection
                      ? _gold
                      : Colors.white38,
                  fontSize: compact ? 11 : 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        SizedBox(
          width: compact ? 170 : 220,
          height: compact ? 40 : 48,
          child: OutlinedButton(
            onPressed:
            hasSelection && !_openingGame
                ? _startGame
                : null,

            style: OutlinedButton.styleFrom(
              foregroundColor: _gold,

              disabledForegroundColor:
              Colors.white24,

              backgroundColor: hasSelection
                  ? const Color(0x403D2B13)
                  : const Color(0xFF17131B),

              side: BorderSide(
                color: hasSelection
                    ? _gold
                    : const Color(0xFF514657),
                width: 1.5,
              ),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),

              minimumSize: Size.zero,

              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),

              tapTargetSize:
              MaterialTapTargetSize.shrinkWrap,
            ),

            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.play_arrow_rounded,
                    size: compact ? 21 : 25,
                  ),

                  const SizedBox(width: 7),

                  Text(
                    'INICIAR TURNO',
                    style: TextStyle(
                      fontSize: compact ? 12 : 15,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09070D),

      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/scenarios/main_menu_background.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            filterQuality: FilterQuality.none,
          ),

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xE009070D),
                  Color(0xC009070D),
                  Color(0xF009070D),
                ],
              ),
            ),
          ),

          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SelectionScanlinePainter(),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxHeight < 450 ||
                        constraints.maxWidth < 500;

                final landscape =
                    constraints.maxWidth >=
                        constraints.maxHeight;

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 28,
                    vertical: compact ? 8 : 18,
                  ),

                  child: Column(
                    children: [
                      _buildHeader(compact),

                      SizedBox(
                        height: compact ? 8 : 14,
                      ),

                      _buildDivider(),

                      SizedBox(
                        height: compact ? 10 : 18,
                      ),

                      Expanded(
                        child: _buildCharacters(
                          compact,
                          landscape,
                        ),
                      ),

                      SizedBox(
                        height: compact ? 10 : 18,
                      ),

                      _buildDivider(),

                      SizedBox(
                        height: compact ? 8 : 14,
                      ),

                      _buildFooter(compact),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionScanlinePainter
    extends CustomPainter {
  const _SelectionScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x16000000)
      ..strokeWidth = 1;

    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _SelectionScanlinePainter oldDelegate,
      ) {
    return false;
  }
}
