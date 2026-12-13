import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/menu_audio_service.dart';
import '../services/notification_service.dart';
import '../widgets/menu_atmosphere.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with WidgetsBindingObserver {
  static const Color _gold = Color(0xFFE0B34C);
  static const Color _cream = Color(0xFFE4D9C5);

  late final MenuAudioService _audio;

  final _notificationService = NotificationService();

  late final Stream<int> _unreadNotifications;

  ModalRoute<dynamic>? _menuRoute;

  bool _openingPage = false;
  bool _appIsActive = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _audio = MenuAudioService();

    MenuAudioService.mutedListenable.addListener(_onSoundPreferenceChanged);

    _unreadNotifications = _notificationService.watchUnreadCount();

    final lifecycleState = WidgetsBinding.instance.lifecycleState;

    _appIsActive =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);

    if (!identical(route, _menuRoute)) {
      _menuRoute?.animation?.removeStatusListener(_onRouteAnimationChanged);

      _menuRoute?.secondaryAnimation?.removeStatusListener(
        _onRouteAnimationChanged,
      );

      _menuRoute = route;

      _menuRoute?.animation?.addStatusListener(_onRouteAnimationChanged);

      _menuRoute?.secondaryAnimation?.addStatusListener(
        _onRouteAnimationChanged,
      );
    }

    _restoreMenuAudio();
  }

  void _onRouteAnimationChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _restoreMenuAudio();
    }
  }

  void _restoreMenuAudio() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openingPage) return;

      if (!_appIsActive || _menuRoute?.isCurrent == false) {
        unawaited(_audio.suspend());
        return;
      }

      unawaited(_audio.startAmbience());
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appIsActive = state == AppLifecycleState.resumed;

    if (_appIsActive) {
      _restoreMenuAudio();
    } else {
      unawaited(_audio.suspend());
    }
  }

  Future<void> _openPage(String location, {bool startGame = false}) async {
    if (_openingPage || !_appIsActive || _menuRoute?.isCurrent == false) {
      return;
    }

    _openingPage = true;

    Future<void>? navigation;

    try {
      if (startGame) {
        await _audio.playStart();
      } else {
        await _audio.playClick();
      }

      await _audio.pauseAmbience();

      if (!mounted || !_appIsActive) return;

      navigation = context.push<void>(location);
    } finally {
      _openingPage = false;

      if (mounted) {
        _restoreMenuAudio();
      }
    }

    await navigation;

    if (mounted) {
      _restoreMenuAudio();
    }
  }

  Future<void> _signOut() async {
    if (_openingPage || !_appIsActive) return;

    _openingPage = true;

    try {
      await _audio.playClick();
      await _audio.pauseAmbience();

      if (!mounted) return;

      await context.read<AuthProvider>().signOut();
    } finally {
      _openingPage = false;

      if (mounted) {
        _restoreMenuAudio();
      }
    }
  }

  void _onSoundPreferenceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleSound() {
    if (_openingPage || !_appIsActive) return;

    setState(() {
      unawaited(_audio.toggleMute());
    });
  }

  // BOTAO DE NOTIFICACOES

  Widget _buildNotificationButton() {
    return Positioned(
      top: 16,
      right: 78,
      child: SafeArea(
        child: StreamBuilder<int>(
          stream: _unreadNotifications,
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;

            return Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: () => _openPage('/notifications'),
                tooltip: snapshot.hasError
                    ? 'Notificações — erro de ligação'
                    : 'Notificações ($count por ler)',
                icon: Badge(
                  isLabelVisible: count > 0,
                  backgroundColor: Colors.red.shade800,
                  textColor: Colors.white,
                  label: Text(count > 99 ? '99+' : '$count'),
                  child: Icon(
                    count > 0
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none_rounded,
                    color: _gold,
                    size: 25,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSoundButton() {
    final muted = _audio.isMuted;

    return Positioned(
      top: 16,
      right: 20,
      child: SafeArea(
        child: Material(
          color: Colors.black.withValues(alpha: 0.55),
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: _toggleSound,
            tooltip: muted ? 'Ativar som' : 'Silenciar som',
            icon: Icon(
              muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: muted ? Colors.white54 : _gold,
              size: 25,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _menuRoute?.animation?.removeStatusListener(_onRouteAnimationChanged);

    _menuRoute?.secondaryAnimation?.removeStatusListener(
      _onRouteAnimationChanged,
    );

    MenuAudioService.mutedListenable.removeListener(_onSoundPreferenceChanged);

    unawaited(_audio.dispose());

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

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
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xB009070D),
                  Color(0x6009070D),
                  Color(0x1009070D),
                  Colors.transparent,
                ],
                stops: [0.0, 0.30, 0.55, 1.0],
              ),
            ),
          ),

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x40000000),
                  Colors.transparent,
                  Color(0x70000000),
                ],
              ),
            ),
          ),

          const Positioned.fill(child: MenuAtmosphere()),

          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _ScanlinePainter()),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 450;

                final horizontalPadding = constraints.maxWidth < 500
                    ? 20.0
                    : 32.0;

                final verticalPadding = compact ? 12.0 : 24.0;

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: verticalPadding,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 250,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'O TURNO DA NOITE COMEÇOU',
                              style: TextStyle(
                                color: const Color(0xFF9C8EA3),
                                fontSize: compact ? 9 : 11,
                                fontFamily: 'monospace',
                                letterSpacing: 2,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 5),

                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'THE LAST',
                                style: TextStyle(
                                  color: _cream,
                                  fontSize: compact ? 37 : 48,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  height: 1.0,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black,
                                      offset: Offset(3, 3),
                                      blurRadius: 3,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'SHIFT',
                                style: TextStyle(
                                  color: _gold,
                                  fontSize: compact ? 48 : 64,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 8,
                                  height: 1.0,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xFF5C3813),
                                      offset: Offset(3, 3),
                                    ),
                                    Shadow(
                                      color: Colors.black,
                                      offset: Offset(5, 5),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 7),

                            Text(
                              'Olá, ${profile?.username ?? '...'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: compact ? 11 : 13,
                                fontFamily: 'monospace',
                              ),
                            ),

                            SizedBox(height: compact ? 8 : 14),

                            Container(
                              height: 1,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFE0B34C),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: compact ? 8 : 14),

                            _MenuButton(
                              label: 'JOGAR',
                              icon: Icons.play_arrow_rounded,
                              primary: true,
                              compact: compact,
                              onTap: () =>
                                  _openPage('/select-night', startGame: true),
                            ),

                            _MenuButton(
                              label: 'PERFIL',
                              icon: Icons.person_outline_rounded,
                              compact: compact,
                              onTap: () => _openPage('/profile'),
                            ),

                            _MenuButton(
                              label: 'RANKING',
                              icon: Icons.emoji_events_outlined,
                              compact: compact,
                              onTap: () => _openPage('/ranking'),
                            ),

                            if (auth.isAdmin)
                              _MenuButton(
                                label: 'ADMINISTRAÇÃO',
                                icon: Icons.admin_panel_settings_outlined,
                                compact: compact,
                                onTap: () => _openPage('/admin'),
                              ),

                            if (auth.canAccessAdminTest)
                              _MenuButton(
                                label: 'MODO DE TESTE',
                                icon: Icons.science_outlined,
                                compact: compact,
                                onTap: () => _openPage('/admin/test'),
                              ),

                            _MenuButton(
                              label: 'TERMINAR SESSÃO',
                              icon: Icons.logout_rounded,
                              destructive: true,
                              compact: compact,
                              onTap: _signOut,
                            ),

                            SizedBox(height: compact ? 5 : 10),

                            Text(
                              'SOBREVIVE ATÉ ÀS 06:00',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: compact ? 9 : 10,
                                fontFamily: 'monospace',
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Positioned(
            top: 16,
            right: 136,
            child: SafeArea(
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: () => _openPage('/settings'),
                  tooltip: 'Definicoes',
                  icon: const Icon(
                    Icons.settings_outlined,
                    color: _gold,
                    size: 25,
                  ),
                ),
              ),
            ),
          ),

          _buildNotificationButton(),

          _buildSoundButton(),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;
  final bool destructive;
  final bool compact;

  const _MenuButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.destructive = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color foregroundColor;

    if (primary) {
      foregroundColor = const Color(0xFFE0B34C);
    } else if (destructive) {
      foregroundColor = const Color(0xFFCC8585);
    } else {
      foregroundColor = const Color(0xFFD4C9D9);
    }

    final borderColor = primary
        ? const Color(0xFFE0B34C)
        : const Color(0xFF514657);

    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 7),
      child: SizedBox(
        width: double.infinity,
        height: compact ? 34 : 43,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            backgroundColor: primary
                ? const Color(0x242E2110)
                : const Color(0xC0131017),
            side: BorderSide(color: borderColor, width: primary ? 1.5 : 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            children: [
              Icon(icon, size: compact ? 18 : 21),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 12 : 14,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    letterSpacing: 1.3,
                  ),
                ),
              ),

              if (primary) const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x16000000)
      ..strokeWidth = 1;

    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter oldDelegate) {
    return false;
  }
}
