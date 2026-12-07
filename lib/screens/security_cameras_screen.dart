import 'package:flutter/material.dart';

class SecurityCamerasScreen extends StatefulWidget {
  final VoidCallback onClose;

  const SecurityCamerasScreen({
    super.key,
    required this.onClose,
  });

  @override
  State<SecurityCamerasScreen> createState() =>
      _SecurityCamerasScreenState();
}

class _SecurityCamerasScreenState
    extends State<SecurityCamerasScreen> {
  int selectedCamera = 0;

  final List<String> cameraNames = [
    'SALA DE FESTAS',
    'CORREDOR',
  ];

  final List<String> cameraAssets = [
    'assets/images/scenarios/party_room.png',
    'assets/images/scenarios/hallway.png',
  ];

  static const Color cameraGreen = Color(0xFF91C99B);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0B100D),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.videocam,
                    color: cameraGreen,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'SECURITY CAMERA SYSTEM',
                    style: TextStyle(
                      color: cameraGreen,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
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
              const SizedBox(height: 10),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Container(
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
                            Image.asset(
                              cameraAssets[selectedCamera],
                              fit: BoxFit.contain,
                              filterQuality:
                              FilterQuality.none,
                              color: const Color(0xFF9BAE9D),
                              colorBlendMode:
                              BlendMode.modulate,
                            ),
                            IgnorePointer(
                              child: CustomPaint(
                                painter: _ScanlinePainter(),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                color: Colors.black87,
                                padding:
                                const EdgeInsets.all(8),
                                child: Text(
                                  'CAM 0${selectedCamera + 1}',
                                  style: const TextStyle(
                                    color: cameraGreen,
                                    fontFamily: 'monospace',
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 10,
                              left: 10,
                              child: Container(
                                color: Colors.black87,
                                padding:
                                const EdgeInsets.all(8),
                                child: Text(
                                  cameraNames[selectedCamera],
                                  style: const TextStyle(
                                    color: cameraGreen,
                                    fontFamily: 'monospace',
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'CAMERAS',
                            style: TextStyle(
                              color: cameraGreen,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...List.generate(
                            cameraNames.length,
                                (index) {
                              final isSelected =
                                  selectedCamera == index;

                              return Padding(
                                padding:
                                const EdgeInsets.only(
                                  bottom: 10,
                                ),
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      selectedCamera = index;
                                    });
                                  },
                                  child: Container(
                                    padding:
                                    const EdgeInsets.all(
                                      10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(
                                        0xFF253D2B,
                                      )
                                          : const Color(
                                        0xFF141E17,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? cameraGreen
                                            : const Color(
                                          0xFF405247,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                      children: [
                                        Text(
                                          'CAM 0${index + 1}',
                                          style:
                                          const TextStyle(
                                            color: cameraGreen,
                                            fontFamily:
                                            'monospace',
                                            fontWeight:
                                            FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(
                                          height: 5,
                                        ),
                                        Text(
                                          cameraNames[index],
                                          style:
                                          const TextStyle(
                                            color:
                                            Colors.white70,
                                            fontSize: 10,
                                            fontFamily:
                                            'monospace',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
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

class _ScanlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x22000000)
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
      covariant CustomPainter oldDelegate,
      ) {
    return false;
  }
}
