import 'dart:math' as math;

import 'package:flutter/material.dart';

// Individual task IDs: each room has two independently scored objectives.
enum NightTask {
  cleaning,
  cleaning2,
  cleaning3,
  wires,
  cameras,
  orders,
  breakers,
  terminal,
}

class NightTaskScreen extends StatefulWidget {
  const NightTaskScreen({
    super.key,
    required this.task,
    required this.onComplete,
    required this.onClose,
  });
  final NightTask task;
  final VoidCallback onComplete;
  final VoidCallback onClose;

  static const totalTasks = 8;

  static int pointsFor(NightTask task) => switch (task) {
    NightTask.cleaning || NightTask.cleaning2 || NightTask.cleaning3 => 100,
    NightTask.wires => 150,
    NightTask.cameras => 200,
    NightTask.orders => 150,
    NightTask.breakers => 200,
    NightTask.terminal => 250,
  };

  static int bonusFor(NightTask task, Duration duration) {
    final (maxBonus, limitSeconds) = switch (task) {
      NightTask.cleaning ||
      NightTask.cleaning2 ||
      NightTask.cleaning3 => (60, 25),
      NightTask.orders => (80, 22),
      NightTask.wires => (90, 28),
      NightTask.breakers => (110, 26),
      NightTask.cameras => (120, 30),
      NightTask.terminal => (140, 20),
    };
    final factor = (1 - duration.inMilliseconds / (limitSeconds * 1000)).clamp(
      0.0,
      1.0,
    );
    return (maxBonus * factor).round();
  }

  static String titleFor(NightTask task) => switch (task) {
    NightTask.cleaning => 'LIMPAR MESA 1',
    NightTask.cleaning2 => 'LIMPAR MESA 2',
    NightTask.cleaning3 => 'LIMPAR MESA 3',
    NightTask.wires => 'QUADRO ELÉTRICO',
    NightTask.cameras => 'RECUPERAR VIGILÂNCIA',
    NightTask.orders => 'ORGANIZAR ENCOMENDAS',
    NightTask.breakers => 'REATIVAR DISJUNTORES',
    NightTask.terminal => 'TERMINAL DE SEGURANÇA',
  };
  @override
  State<NightTaskScreen> createState() => _NightTaskScreenState();
}

const _gold = Color(0xFFD4B468);
const _green = Color(0xFF91C99B);
const _red = Color(0xFFE27770);
const _panel = Color(0xFF17151D);
const _wireColors = [
  Color(0xFFEF5350),
  Color(0xFF448AFF),
  Color(0xFF66BB6A),
  Color(0xFFFDD835),
  Color(0xFFAB78DD),
  Color(0xFFF08B43),
];
const _wireSymbols = ['A', 'B', 'C', 'D', 'E', 'F'];

class _NightTaskScreenState extends State<NightTaskScreen> {
  final _random = math.Random();
  bool _finished = false;
  String _status = '';
  bool _error = false;
  late final List<int> _wireOrder;
  final Set<int> _wired = {};
  int? _dragWire;
  Offset? _wireTip;
  late final List<Offset> _stains;
  final Set<int> _cleaned = {};
  final Map<int, double> _dirtRemoved = {};
  Offset? _lastWipe;
  Offset? _sponge;
  late final List<double> _cameraTargets;
  final Set<int> _online = {};
  int _camera = 0;
  double _signal = 0;
  late final List<int> _orders;
  late List<int> _items;
  int _orderIndex = 0;
  late final List<int> _breakerSequence;
  int _breakerIndex = 0;
  late final String _pin;
  String _entered = '';
  bool _showPin = true;

  @override
  void initState() {
    super.initState();
    _wireOrder = List.generate(6, (i) => i)..shuffle(_random);
    if (_wireOrder.asMap().entries.every((e) => e.key == e.value)) {
      _wireOrder.add(_wireOrder.removeAt(0));
    }
    _stains = [
      for (var row = 0; row < 2; row++)
        for (var col = 0; col < 5; col++)
          Offset(
            .18 + col * .16 + (_random.nextDouble() - .5) * .05,
            .36 + row * .30 + (_random.nextDouble() - .5) * .07,
          ),
    ];
    _cameraTargets = List.generate(3, (_) => 22.0 + _random.nextInt(57));
    _orders = List.generate(8, (_) => _random.nextInt(4));
    _items = List.generate(4, (i) => i)..shuffle(_random);
    _breakerSequence = List.generate(6, (i) => i)..shuffle(_random);
    _pin = List.generate(5, (_) => _random.nextInt(10)).join();
  }

  void _message(String value, {bool error = false}) {
    _status = value;
    _error = error;
  }

  void _complete() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onComplete();
  }

  Widget _label(String text, {Color color = _gold, double size = 11}) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: .6,
    ),
  );
  Widget _instruction(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: _label(text, color: Colors.white70),
  );
  Widget _progress(int count, int total, String suffix) => Row(
    children: [
      Expanded(
        child: LinearProgressIndicator(
          value: count / total,
          color: _green,
          backgroundColor: Colors.white12,
          minHeight: 4,
        ),
      ),
      const SizedBox(width: 10),
      _label('$count/$total $suffix'),
    ],
  );
  ButtonStyle get _buttonStyle => OutlinedButton.styleFrom(
    foregroundColor: _gold,
    backgroundColor: const Color(0xFF211E29),
    side: const BorderSide(color: Color(0xFF63563B)),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  );

  // Coordinates use the actual drawing area, so terminals never move.
  Widget _wires() => Column(
    children: [
      _instruction(
        'Arrasta cada cabo até ao terminal com a mesma letra e cor.',
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            Offset start(int i) => _WireBoard.left(size, i);
            Offset end(int i) => _WireBoard.right(size, i);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) {
                int? selected;
                double nearest = size.height / 12;
                for (var i = 0; i < 6; i++) {
                  if (_wired.contains(i)) continue;
                  final distance = (d.localPosition.dy - start(i).dy).abs();
                  if ((d.localPosition.dx - start(i).dx).abs() <= 37 &&
                      distance < nearest) {
                    nearest = distance;
                    selected = i;
                  }
                }
                if (selected == null) return;
                setState(() {
                  _dragWire = selected;
                  _wireTip = d.localPosition;
                  _message('');
                });
              },
              onPanUpdate: (d) {
                if (_dragWire != null) {
                  setState(() => _wireTip = d.localPosition);
                }
              },
              onPanCancel: () => setState(() {
                _dragWire = null;
                _wireTip = null;
              }),
              onPanEnd: (_) {
                final wire = _dragWire;
                final tip = _wireTip;
                if (wire == null || tip == null) return;
                final row = _wireOrder.indexOf(wire);
                final target = end(row);
                final correct =
                    (tip.dx - target.dx).abs() <= 38 &&
                    (tip.dy - target.dy).abs() <= size.height / 12;
                setState(() {
                  if (correct) {
                    _wired.add(wire);
                    _message('Ligação estabelecida.');
                  } else {
                    _message(
                      'Terminal incorreto. Tenta novamente.',
                      error: true,
                    );
                  }
                  _dragWire = null;
                  _wireTip = null;
                });
                if (_wired.length == 6) _complete();
              },
              child: CustomPaint(
                painter: _WireBoard(
                  _wireOrder,
                  Set.of(_wired),
                  _dragWire,
                  _wireTip,
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 7),
      _progress(_wired.length, 6, 'CABOS'),
    ],
  );

  Widget _cleaning() => Column(
    children: [
      _instruction(
        'Esfrega as manchas até desaparecerem. Uma mesa, uma missão.',
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            void wipe(Offset p) {
              final a = _lastWipe ?? p;
              final delta = p - a;
              setState(() {
                _sponge = p;
                for (var i = 0; i < _stains.length; i++) {
                  final s = Offset(
                    _stains[i].dx * size.width,
                    _stains[i].dy * size.height,
                  );
                  final dot =
                      (s.dx - a.dx) * delta.dx + (s.dy - a.dy) * delta.dy;
                  final t = delta.distanceSquared == 0
                      ? 0.0
                      : (dot / delta.distanceSquared)
                            .clamp(0.0, 1.0)
                            .toDouble();
                  if (_cleaned.contains(i)) continue;
                  if ((s - (a + delta * t)).distance < 22 &&
                      delta.distance > 0) {
                    final removed =
                        (_dirtRemoved[i] ?? 0) + math.min(delta.distance, 22.0);
                    _dirtRemoved[i] = removed;
                    if (removed >= 32) _cleaned.add(i);
                  }
                }
                _lastWipe = p;
              });
              if (_cleaned.length == _stains.length) _complete();
            }

            void stop() {
              if (mounted && !_finished) {
                setState(() {
                  _lastWipe = null;
                  _sponge = null;
                });
              }
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => wipe(d.localPosition),
              onPanUpdate: (d) => wipe(d.localPosition),
              onPanEnd: (_) => stop(),
              onPanCancel: stop,
              child: CustomPaint(
                painter: _TableBoard(
                  _stains,
                  Set.of(_cleaned),
                  _sponge,
                  Map.of(_dirtRemoved),
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 7),
      _progress(_cleaned.length, _stains.length, 'MANCHAS'),
    ],
  );

  double get _quality => (100 - (_signal - _cameraTargets[_camera]).abs() * 2.5)
      .clamp(0.0, 100.0)
      .toDouble();
  static const _cameraNames = ['SALA DE FESTAS', 'CORREDOR', 'ESCRITÓRIO'];
  static const _cameraAssets = [
    'assets/images/scenarios/party_room.png',
    'assets/images/scenarios/hallway.png',
    'assets/images/scenarios/security_office.png',
  ];

  Widget _cameras() => Column(
    children: [
      _instruction(
        'Seleciona a câmara, ajusta a frequência e carrega em SINCRONIZAR.',
      ),
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A100D),
                  border: Border.all(
                    color: _quality >= 90 ? _green : const Color(0xFF52685D),
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _cameraAssets[_camera],
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.none,
                        color: const Color(0xFF9AC7AE),
                        colorBlendMode: BlendMode.modulate,
                      ),
                      CustomPaint(
                        painter: _CameraFeed(
                          _camera,
                          _online.contains(_camera),
                          _quality,
                        ),
                      ),
                      Positioned(
                        top: 5,
                        left: 6,
                        child: _label(
                          'CAM 0${_camera + 1}  /  ${_cameraNames[_camera]}',
                          color: _green,
                          size: 9,
                        ),
                      ),
                      Positioned(
                        bottom: 5,
                        right: 6,
                        child: _label(
                          _quality >= 90 ? 'SINAL ESTÁVEL' : 'A PROCURAR SINAL',
                          color: _quality >= 90 ? _green : _red,
                          size: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: _buttonStyle.copyWith(
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 5),
                              ),
                              minimumSize: const WidgetStatePropertyAll(
                                Size.zero,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              side: WidgetStatePropertyAll(
                                BorderSide(
                                  color: _online.contains(i)
                                      ? _green
                                      : i == _camera
                                      ? _gold
                                      : Colors.white24,
                                ),
                              ),
                            ),
                            onPressed: _online.contains(i)
                                ? null
                                : () => setState(() {
                                    _camera = i;
                                    _signal = 0;
                                    _message('');
                                  }),
                            child: Row(
                              children: [
                                Icon(
                                  _online.contains(i)
                                      ? Icons.check_circle
                                      : Icons.videocam_outlined,
                                  color: _online.contains(i) ? _green : _gold,
                                  size: 15,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    'CAM 0${i + 1} · ${_online.contains(i) ? 'ONLINE' : 'OFFLINE'}',
                                    style: TextStyle(
                                      color: _online.contains(i)
                                          ? _green
                                          : Colors.white70,
                                      fontSize: 9,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 5),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: CustomPaint(
                painter: _WaveBoard(_signal, _cameraTargets[_camera]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _label(
            '${_quality.round()}% SINAL',
            color: _quality >= 90 ? _green : _gold,
            size: 10,
          ),
        ],
      ),
      Row(
        children: [
          _label('FREQ.', size: 9),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              ),
              child: Slider(
                value: _signal,
                min: 0,
                max: 100,
                activeColor: _gold,
                onChanged: (v) => setState(() {
                  _signal = v;
                  _message('');
                }),
              ),
            ),
          ),
          OutlinedButton(
            style: _buttonStyle,
            onPressed: _quality < 90 || _online.contains(_camera)
                ? null
                : () {
                    setState(() {
                      _online.add(_camera);
                      _message('Transmissão recuperada.');
                      if (_online.length < 3) {
                        _camera = List.generate(
                          3,
                          (i) => i,
                        ).firstWhere((i) => !_online.contains(i));
                        _signal = 0;
                      }
                    });
                    if (_online.length == 3) _complete();
                  },
            child: const Text('SINCRONIZAR', style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
      _progress(_online.length, 3, 'CÂMARAS'),
    ],
  );

  static const _foodIcons = [
    Icons.local_pizza,
    Icons.local_drink,
    Icons.cake,
    Icons.fastfood,
  ];
  static const _foodNames = ['PIZZA', 'BEBIDA', 'BOLO', 'HAMBÚRGUER'];
  Widget _ordersTask() => Column(
    children: [
      _instruction('Prepara as oito encomendas pela ordem indicada no talão.'),
      Expanded(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(9),
                color: const Color(0xFF2C2820),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _label('TALÃO #${_orderIndex + 1}'),
                    const SizedBox(height: 6),
                    Icon(
                      _foodIcons[_orders[_orderIndex]],
                      color: _gold,
                      size: 38,
                    ),
                    _label(_foodNames[_orders[_orderIndex]]),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  for (var row = 0; row < 2; row++)
                    Expanded(
                      child: Row(
                        children: [
                          for (var col = 0; col < 2; col++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: OutlinedButton(
                                  style: _buttonStyle,
                                  onPressed: () {
                                    final item = _items[row * 2 + col];
                                    if (item != _orders[_orderIndex]) {
                                      setState(() {
                                        _orderIndex = 0;
                                        _message(
                                          'Pedido errado. Recomeça o talão.',
                                          error: true,
                                        );
                                      });
                                      return;
                                    }
                                    if (_orderIndex == 7) {
                                      _complete();
                                      return;
                                    }
                                    setState(() {
                                      _orderIndex++;
                                      _items.shuffle(_random);
                                      _message('Pedido correto.');
                                    });
                                  },
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _foodIcons[_items[row * 2 + col]],
                                        size: 22,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: _label(
                                          _foodNames[_items[row * 2 + col]],
                                          size: 9,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
      const SizedBox(height: 7),
      _progress(_orderIndex, 8, 'PEDIDOS'),
    ],
  );

  Widget _breakers() => Column(
    children: [
      _instruction('Ativa os disjuntores pela sequência de segurança.'),
      Container(
        padding: const EdgeInsets.all(6),
        color: Colors.black54,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _label(
                  '${_breakerSequence[i] + 1}',
                  color: i < _breakerIndex
                      ? _green
                      : i == _breakerIndex
                      ? _gold
                      : Colors.white54,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: Row(
          children: [
            for (var i = 0; i < 6; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: OutlinedButton(
                    style: _buttonStyle,
                    onPressed: _breakerSequence.take(_breakerIndex).contains(i)
                        ? null
                        : () {
                            if (i != _breakerSequence[_breakerIndex]) {
                              setState(() {
                                _breakerIndex = 0;
                                _message(
                                  'Sobrecarga. Sequência reiniciada.',
                                  error: true,
                                );
                              });
                              return;
                            }
                            if (_breakerIndex == 5) {
                              _complete();
                              return;
                            }
                            setState(() {
                              _breakerIndex++;
                              _message('Circuito ativo.');
                            });
                          },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _label('D${i + 1}', size: 10),
                        const SizedBox(height: 5),
                        Container(
                          width: 24,
                          height: 45,
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            border: Border.all(color: Colors.white24),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          alignment:
                              _breakerSequence.take(_breakerIndex).contains(i)
                              ? Alignment.topCenter
                              : Alignment.bottomCenter,
                          child: Container(
                            margin: const EdgeInsets.all(3),
                            height: 18,
                            color:
                                _breakerSequence.take(_breakerIndex).contains(i)
                                ? _green
                                : _red,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _label(
                          _breakerSequence.take(_breakerIndex).contains(i)
                              ? 'ON'
                              : 'OFF',
                          size: 9,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 7),
      _progress(_breakerIndex, 6, 'CIRCUITOS'),
    ],
  );

  Widget _terminal() => Column(
    children: [
      _instruction(
        'Memoriza o código de cinco dígitos e introduz-o no terminal.',
      ),
      Expanded(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(8),
                color: const Color(0xFF0D211A),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _label('ACESSO RESTRITO', color: _green),
                    const SizedBox(height: 8),
                    _label(
                      _showPin ? _pin : _entered.padRight(5, '·'),
                      color: _green,
                      size: 23,
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      style: _buttonStyle,
                      onPressed: () => setState(() {
                        _showPin = !_showPin;
                        _entered = '';
                        _message('');
                      }),
                      child: Text(_showPin ? 'MEMORIZEI' : 'REVER CÓDIGO'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  for (var row = 0; row < 4; row++)
                    Expanded(
                      child: Row(
                        children: [
                          for (var col = 0; col < 3; col++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: OutlinedButton(
                                  style: _buttonStyle.copyWith(
                                    padding: const WidgetStatePropertyAll(
                                      EdgeInsets.zero,
                                    ),
                                    minimumSize: const WidgetStatePropertyAll(
                                      Size.zero,
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: _showPin
                                      ? null
                                      : () {
                                          final key = row * 3 + col;
                                          if (key == 9) {
                                            setState(() => _entered = '');
                                            return;
                                          }
                                          if (key == 11) {
                                            if (_entered == _pin) {
                                              _complete();
                                              return;
                                            }
                                            setState(() {
                                              _entered = '';
                                              _message(
                                                'Código incorreto.',
                                                error: true,
                                              );
                                            });
                                            return;
                                          }
                                          if (_entered.length < 5) {
                                            setState(
                                              () => _entered += key == 10
                                                  ? '0'
                                                  : '${key + 1}',
                                            );
                                          }
                                        },
                                  child: Text(
                                    row * 3 + col == 9
                                        ? 'CLR'
                                        : row * 3 + col == 10
                                        ? '0'
                                        : row * 3 + col == 11
                                        ? 'OK'
                                        : '${row * 3 + col + 1}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ),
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
      const SizedBox(height: 7),
      _progress(_entered.length, 5, 'DÍGITOS'),
    ],
  );

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xE808070C),
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) => Center(
          child: Container(
            width: math.min(c.maxWidth - 16, 690.0),
            height: math.min(c.maxHeight - 12, 340.0),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            decoration: BoxDecoration(
              color: _panel,
              border: Border.all(color: const Color(0xFF74613D)),
              borderRadius: BorderRadius.circular(7),
              boxShadow: const [
                BoxShadow(color: Colors.black87, blurRadius: 18),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'FAZBEAR // MANUTENÇÃO NOTURNA',
                            style: TextStyle(
                              color: _gold,
                              fontSize: 9,
                              letterSpacing: 1.3,
                            ),
                          ),
                          Text(
                            NightTaskScreen.titleFor(widget.task),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _label(
                      '+${NightTaskScreen.pointsFor(widget.task)} PTS',
                      color: _green,
                    ),
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, color: _gold, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Fechar tarefa',
                    ),
                  ],
                ),
                const Divider(height: 8, color: Color(0xFF554831)),
                Expanded(
                  child: switch (widget.task) {
                    NightTask.wires => _wires(),
                    NightTask.cleaning ||
                    NightTask.cleaning2 ||
                    NightTask.cleaning3 => _cleaning(),
                    NightTask.cameras => _cameras(),
                    NightTask.orders => _ordersTask(),
                    NightTask.breakers => _breakers(),
                    NightTask.terminal => _terminal(),
                  },
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: 15,
                  child: _label(
                    _status.isEmpty
                        ? 'ATENÇÃO // O TURNO CONTINUA A DECORRER'
                        : _status,
                    color: _status.isEmpty || _error ? _red : _green,
                    size: 9,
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

void _drawText(
  Canvas canvas,
  String text,
  Offset center, {
  Color color = _gold,
  double size = 10,
}) {
  final p = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.bold,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(canvas, center - Offset(p.width / 2, p.height / 2));
}

class _WireBoard extends CustomPainter {
  _WireBoard(this.order, this.connected, this.active, this.tip);
  final List<int> order;
  final Set<int> connected;
  final int? active;
  final Offset? tip;
  static Offset left(Size s, int i) => Offset(46, s.height * (i + .5) / 6);
  static Offset right(Size s, int i) =>
      Offset(s.width - 46, s.height * (i + .5) / 6);
  void cable(Canvas canvas, Offset a, Offset b, Color color) {
    final dx = (b.dx - a.dx) * .42;
    final p = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.black
        ..strokeWidth = 9
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(b, 3, Paint()..color = const Color(0xFFD8CBB2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      Paint()..color = const Color(0xFF24262A),
    );
    for (var i = 0; i < 6; i++) {
      final a = left(size, i);
      final b = right(size, i);
      for (final p in [a, b]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: p,
              width: 76,
              height: math.min(24.0, size.height / 6 - 2),
            ),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF111217),
        );
      }
      if (connected.contains(i)) {
        cable(canvas, a, right(size, order.indexOf(i)), _wireColors[i]);
      } else if (active != i) {
        cable(canvas, a, a + const Offset(17, 0), _wireColors[i]);
      }
    }
    if (active != null && tip != null) {
      cable(canvas, left(size, active!), tip!, _wireColors[active!]);
    }
    for (var i = 0; i < 6; i++) {
      final a = left(size, i);
      final b = right(size, i);
      canvas.drawCircle(a, 6, Paint()..color = _wireColors[i]);
      canvas.drawCircle(b, 6, Paint()..color = _wireColors[order[i]]);
      _drawText(
        canvas,
        _wireSymbols[i],
        a - const Offset(21, 0),
        color: Colors.white,
      );
      _drawText(
        canvas,
        _wireSymbols[order[i]],
        b + const Offset(21, 0),
        color: Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WireBoard oldDelegate) => true;
}

class _TableBoard extends CustomPainter {
  _TableBoard(this.stains, this.cleaned, this.sponge, this.removed);
  final List<Offset> stains;
  final Set<int> cleaned;
  final Offset? sponge;
  final Map<int, double> removed;

  @override
  void paint(Canvas canvas, Size s) {
    final bounds = Offset.zero & s;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF201922));
    final table = Rect.fromLTWH(
      s.width * .04,
      s.height * .08,
      s.width * .92,
      s.height * .84,
    );
    final rr = RRect.fromRectAndRadius(table, const Radius.circular(15));
    canvas.drawRRect(
      rr.shift(const Offset(0, 4)),
      Paint()..color = Colors.black54,
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFB88A94), Color(0xFF76515E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(table),
    );
    canvas.save();
    canvas.clipRRect(rr);
    for (var x = table.left; x < table.right; x += 24) {
      for (var y = table.top; y < table.bottom; y += 24) {
        if (((x - table.left) ~/ 24 + (y - table.top) ~/ 24).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(x, y, 24, 24),
            Paint()..color = const Color(0x19601D30),
          );
        }
      }
    }
    // Confetti and cloth texture, not additional obstacles.
    final r = math.Random(28);
    for (var i = 0; i < 65; i++) {
      final x = table.left + r.nextDouble() * table.width;
      final y = table.top + r.nextDouble() * table.height;
      canvas.drawRect(
        Rect.fromLTWH(x, y, 2, 1),
        Paint()..color = const Color(0x22784339),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFFDBB8AD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < stains.length; i++) {
      final p = Offset(stains[i].dx * s.width, stains[i].dy * s.height);
      if (cleaned.contains(i)) {
        canvas.drawCircle(p, 3, Paint()..color = const Color(0x88E4F6D6));
        continue;
      }
      final fade = (1 - (removed[i] ?? 0) / 32).clamp(0.12, 1.0).toDouble();
      final paint = Paint()
        ..color = (i.isEven ? const Color(0xFF48291A) : const Color(0xFF703728))
            .withValues(alpha: fade);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(i * .83);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 31, height: 17),
        paint,
      );
      canvas.drawCircle(const Offset(14, -5), 4, paint);
      canvas.drawCircle(const Offset(-13, 5), 3, paint);
      canvas.restore();
    }
    if (sponge != null) {
      final pad = RRect.fromRectAndRadius(
        Rect.fromCenter(center: sponge!, width: 36, height: 22),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        pad.shift(const Offset(2, 3)),
        Paint()..color = Colors.black45,
      );
      canvas.drawRRect(pad, Paint()..color = const Color(0xFFDDBA5D));
      canvas.drawLine(
        sponge! + const Offset(-14, 8),
        sponge! + const Offset(14, 8),
        Paint()
          ..color = const Color(0xFF407659)
          ..strokeWidth = 5,
      );
      for (var i = -2; i <= 2; i++) {
        canvas.drawCircle(
          sponge! + Offset(i * 5.0, -3),
          1.3,
          Paint()..color = const Color(0xFFB38D40),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TableBoard oldDelegate) => true;
}

class _CameraFeed extends CustomPainter {
  _CameraFeed(this.index, this.online, this.quality);
  final int index;
  final bool online;
  final double quality;
  @override
  void paint(Canvas canvas, Size s) {
    final interference = online
        ? 0.0
        : (1 - quality / 100).clamp(0.0, 1.0).toDouble();
    canvas.drawRect(
      Offset.zero & s,
      Paint()..color = Colors.black.withValues(alpha: .15 + interference * .55),
    );
    for (var y = 0.0; y < s.height; y += 3) {
      canvas.drawLine(
        Offset(0, y),
        Offset(s.width, y),
        Paint()..color = const Color(0x33000000),
      );
    }
    final r = math.Random(index + 43);
    for (var i = 0; i < 70 && interference > 0; i++) {
      final y = r.nextDouble() * s.height;
      final x = r.nextDouble() * s.width;
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(s.width, x + r.nextDouble() * s.width * .65), y),
        Paint()
          ..color = Colors.white.withValues(alpha: interference * .45)
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawCircle(
      Offset(s.width - 11, 12),
      3,
      Paint()..color = interference < .1 ? _green : _red,
    );
  }

  @override
  bool shouldRepaint(covariant _CameraFeed oldDelegate) => true;
}

class _WaveBoard extends CustomPainter {
  _WaveBoard(this.current, this.target);
  final double current;
  final double target;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF0B1713));
    final grid = Paint()..color = const Color(0xFF263F36);
    for (var x = 0.0; x < s.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), grid);
    }
    canvas.drawLine(
      Offset(0, s.height / 2),
      Offset(s.width, s.height / 2),
      grid,
    );
    void wave(double v, Color color) {
      final p = Path();
      for (var x = 0.0; x <= s.width; x += 1) {
        final y =
            s.height / 2 +
            math.sin(x / s.width * math.pi * 2 * (1 + v / 22)) * s.height * .35;
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }

    wave(target, _green);
    wave(current, _gold);
  }

  @override
  bool shouldRepaint(covariant _WaveBoard oldDelegate) => true;
}
