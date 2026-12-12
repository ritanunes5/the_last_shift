import 'package:flutter/material.dart';
import '../game/the_last_shift_game.dart';

class SecurityCamerasScreen extends StatefulWidget {
  const SecurityCamerasScreen({
    super.key,
    required this.game,
    required this.onClose,
  });

  final TheLastShiftGame game;
  final VoidCallback onClose;

  @override
  State<SecurityCamerasScreen> createState() =>
      _SecurityCamerasScreenState();
}

class _SecurityCamerasScreenState
    extends State<SecurityCamerasScreen>
    with SingleTickerProviderStateMixin {
  static const Color cameraGreen = Color(0xFF91C99B);

  late final AnimationController _refresh;

  int selectedCamera = 0;

  final List<String> cameraNames = [
    'SALA DE FESTAS',
    'CORREDOR',
  ];

  final List<GameRoom> cameraRooms = [
    GameRoom.partyRoom,
    GameRoom.hallway,
  ];

  @override
  void initState() {
    super.initState();

    _refresh = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0D120E),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.videocam,
                    color: cameraGreen,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'SECURITY CAMERA SYSTEM',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cameraGreen,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close),
                    label: const Text('FECHAR'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cameraGreen,
                      side: const BorderSide(
                        color: cameraGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Container(
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          border: Border.all(
                            color: cameraGreen,
                            width: 2,
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Center(
                              child: AspectRatio(
                                aspectRatio: 1648 / 928,
                                child: CustomPaint(
                                  painter: _CameraPainter(
                                    game: widget.game,
                                    room: cameraRooms[
                                    selectedCamera
                                    ],
                                    refresh: _refresh,
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 16,
                              left: 16,
                              child: Text(
                                'CAM 0${selectedCamera + 1}',
                                style: const TextStyle(
                                  color: cameraGreen,
                                  fontSize: 16,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              left: 16,
                              child: Container(
                                color: Colors.black87,
                                padding: const EdgeInsets.all(6),
                                child: Text(
                                  cameraNames[selectedCamera],
                                  style: const TextStyle(
                                    color: cameraGreen,
                                    fontSize: 15,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 150,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'CAMERAS',
                              style: TextStyle(
                                color: cameraGreen,
                                fontFamily: 'monospace',
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(2, (index) {
                              final selected =
                                  selectedCamera == index;

                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 10,
                                ),
                                child: Material(
                                  color: selected
                                      ? const Color(0xFF223D29)
                                      : const Color(0xFF151E17),
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        selectedCamera = index;
                                      });
                                    },
                                    child: Container(
                                      padding:
                                      const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: selected
                                              ? cameraGreen
                                              : cameraGreen.withValues(
                                            alpha: 0.30,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'CAM 0${index + 1}',
                                            style: const TextStyle(
                                              color: cameraGreen,
                                              fontFamily: 'monospace',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            cameraNames[index],
                                            style: const TextStyle(
                                              color: cameraGreen,
                                              fontFamily: 'monospace',
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraPainter extends CustomPainter {
  _CameraPainter({
    required this.game,
    required this.room,
    required Listenable refresh,
  }) : super(repaint: refresh);

  final TheLastShiftGame game;
  final GameRoom room;

  @override
  void paint(Canvas canvas, Size size) {
    game.renderSecurityCamera(canvas, size, room);
  }

  @override
  bool shouldRepaint(
      covariant _CameraPainter oldDelegate,
      ) {
    return oldDelegate.game != game ||
        oldDelegate.room != room;
  }
}