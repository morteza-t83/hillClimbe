import 'dart:math' as math;

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'driving_scene.dart';
import 'run_config.dart';
import 'run_state.dart';

const Color _inkColor = Color(0xFF1B2A33);
const Color _creamColor = Color(0xFFFFF4DA);
const Color _fuelHealthyColor = Color(0xFF8FD14F);
const Color _fuelLowColor = Color(0xFFFF6B47);
const Color _coinGoldColor = Color(0xFFFFC62E);
const Color _gasAccentColor = Color(0xFF39C16C);
const Color _brakeAccentColor = Color(0xFFE8523A);

class DrivingController {
  VoidCallback? _onRestart;

  void restart() => _onRestart?.call();

  void _attach(VoidCallback onRestart) => _onRestart = onRestart;

  void _detach() => _onRestart = null;
}

class _DrivingStrings {
  const _DrivingStrings({
    required this.distance,
    required this.gas,
    required this.brake,
    required this.pause,
    required this.resume,
    required this.restartTooltip,
    required this.pauseTitle,
    required this.pauseSubtitle,
    required this.resumeAction,
    required this.restartAction,
  });

  factory _DrivingStrings.of(BuildContext context) {
    final languageCode =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'fa';
    if (languageCode == 'en') {
      return _english;
    }
    return _persian;
  }

  static const _persian = _DrivingStrings(
    distance: _persianDistance,
    gas: 'گاز',
    brake: 'ترمز',
    pause: 'توقف',
    resume: 'ادامه',
    restartTooltip: 'از اول!',
    pauseTitle: 'یه نفس بگیر!',
    pauseSubtitle: 'سکه‌هات امنِ امنه، هر وقت آماده‌ای برگرد تو پیست.',
    resumeAction: 'بریم ادامه!',
    restartAction: 'از اول!',
  );

  static const _english = _DrivingStrings(
    distance: _englishDistance,
    gas: 'Gas',
    brake: 'Brake',
    pause: 'Pause',
    resume: 'Resume',
    restartTooltip: 'Restart',
    pauseTitle: 'Take a breather!',
    pauseSubtitle: 'Your coins are safe. Jump back in whenever you are ready.',
    resumeAction: 'Resume',
    restartAction: 'Restart',
  );

  static String _persianDistance(int meters) => '$meters متر';
  static String _englishDistance(int meters) => '$meters m';

  final String Function(int meters) distance;
  final String gas;
  final String brake;
  final String pause;
  final String resume;
  final String restartTooltip;
  final String pauseTitle;
  final String pauseSubtitle;
  final String resumeAction;
  final String restartAction;
}

class DrivingScreen extends StatefulWidget {
  const DrivingScreen({super.key, this.config, this.controller});

  final RunConfig? config;
  final DrivingController? controller;

  @override
  State<DrivingScreen> createState() => _DrivingScreenState();
}

class _DrivingScreenState extends State<DrivingScreen> {
  late final DrivingScene _scene;
  final FocusNode _focusNode = FocusNode();

  bool _gasPressed = false;
  bool _brakePressed = false;

  @override
  void initState() {
    super.initState();
    _scene = DrivingScene(config: widget.config ?? RunConfig.starter());
    widget.controller?._attach(_restart);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void didUpdateWidget(covariant DrivingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(_restart);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _focusNode.dispose();
    super.dispose();
  }

  void _syncInput() {
    _scene.setInput(ControlInput(gas: _gasPressed, brake: _brakePressed));
  }

  void _setGas(bool pressed) {
    if (_gasPressed == pressed) {
      return;
    }
    setState(() => _gasPressed = pressed);
    _syncInput();
  }

  void _setBrake(bool pressed) {
    if (_brakePressed == pressed) {
      return;
    }
    setState(() => _brakePressed = pressed);
    _syncInput();
  }

  void _restart() {
    setState(() {
      _gasPressed = false;
      _brakePressed = false;
    });
    _scene.restartRun();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final isDown = event is KeyDownEvent || event is KeyRepeatEvent;
    final isUp = event is KeyUpEvent;

    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      if (isDown) _setGas(true);
      if (isUp) _setGas(false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      if (isDown) _setBrake(true);
      if (isUp) _setBrake(false);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape)) {
      if (_scene.simulation.status == RunStatus.running) {
        _scene.pauseRun();
      } else if (_scene.simulation.status == RunStatus.paused) {
        _scene.resumeRun();
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && key == LogicalKeyboardKey.keyR) {
      _restart();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final strings = _DrivingStrings.of(context);
    final appDirection = Directionality.of(context);

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: GameWidget(game: _scene)),
            SafeArea(
              child: Stack(
                children: [
                  ValueListenableBuilder<RunSnapshot>(
                    valueListenable: _scene.snapshotNotifier,
                    builder: (context, snapshot, _) {
                      return Stack(
                        children: [
                          _TopHud(
                            snapshot: snapshot,
                            strings: strings,
                            appDirection: appDirection,
                            onPauseToggle: () {
                              if (snapshot.status == RunStatus.running) {
                                _scene.pauseRun();
                              } else if (snapshot.status == RunStatus.paused) {
                                _scene.resumeRun();
                              }
                            },
                            onRestart: _restart,
                          ),
                          if (snapshot.status == RunStatus.running)
                            _SpeedometerDial(
                              speedMetersPerSecond:
                                  snapshot.speedMetersPerSecond,
                            ),
                          if (snapshot.status == RunStatus.paused)
                            _PauseOverlay(
                              strings: strings,
                              onResume: _scene.resumeRun,
                              onRestart: _restart,
                            ),
                        ],
                      );
                    },
                  ),
                  ValueListenableBuilder<RunSnapshot>(
                    valueListenable: _scene.snapshotNotifier,
                    builder: (context, snapshot, child) {
                      if (snapshot.status != RunStatus.running) {
                        return const SizedBox.shrink();
                      }
                      return child!;
                    },
                    child: _DrivingPedals(
                      strings: strings,
                      gasPressed: _gasPressed,
                      brakePressed: _brakePressed,
                      onGasChanged: _setGas,
                      onBrakeChanged: _setBrake,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHud extends StatelessWidget {
  const _TopHud({
    required this.snapshot,
    required this.strings,
    required this.appDirection,
    required this.onPauseToggle,
    required this.onRestart,
  });

  final RunSnapshot snapshot;
  final _DrivingStrings strings;
  final TextDirection appDirection;
  final VoidCallback onPauseToggle;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final isLowFuel = snapshot.fuelFraction < 0.25;
    final fuelColor = isLowFuel ? _fuelLowColor : _fuelHealthyColor;

    return Positioned(
      top: 10,
      left: 14,
      right: 14,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 174,
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: _inkColor.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isLowFuel
                          ? _fuelLowColor
                          : _creamColor.withValues(alpha: 0.25),
                      width: isLowFuel ? 2.2 : 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_gas_station,
                        color: isLowFuel ? _fuelLowColor : _creamColor,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: LinearProgressIndicator(
                            value: snapshot.fuelFraction,
                            minHeight: 12,
                            backgroundColor: const Color(0xFF52646E),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              fuelColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _inkColor.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _coinGoldColor.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: _coinGoldColor,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${snapshot.coinBalance}',
                        style: const TextStyle(
                          color: _creamColor,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Directionality(
              textDirection: appDirection,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _inkColor.withValues(alpha: 0.84),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _creamColor.withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
                child: Text(
                  strings.distance(snapshot.distanceMeters.floor()),
                  style: const TextStyle(
                    color: _creamColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                _HudIconButton(
                  key: const Key('restart_button'),
                  tooltip: strings.restartTooltip,
                  onPressed: onRestart,
                  icon: Icons.refresh,
                ),
                const SizedBox(width: 8),
                _HudIconButton(
                  key: const Key('pause_button'),
                  tooltip: snapshot.status == RunStatus.paused
                      ? strings.resume
                      : strings.pause,
                  onPressed: snapshot.status == RunStatus.finished
                      ? null
                      : onPauseToggle,
                  icon: snapshot.status == RunStatus.paused
                      ? Icons.play_arrow
                      : Icons.pause,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _inkColor.withValues(alpha: 0.84),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _creamColor.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
            child: Icon(
              icon,
              color: onPressed == null ? Colors.white38 : _creamColor,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedometerDial extends StatelessWidget {
  const _SpeedometerDial({required this.speedMetersPerSecond});

  final double speedMetersPerSecond;

  @override
  Widget build(BuildContext context) {
    final kmh = (speedMetersPerSecond * 3.6).round();
    final fraction = (speedMetersPerSecond / 20.0).clamp(0.0, 1.0);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 8,
      child: IgnorePointer(
        child: Center(
          child: SizedBox(
            width: 132,
            height: 92,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _DialPainter(fraction)),
                ),
                Positioned(
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xD9101B22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _coinGoldColor.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$kmh',
                            style: const TextStyle(
                              color: _coinGoldColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'km/h',
                            style: TextStyle(
                              color: _creamColor.withValues(alpha: 0.78),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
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
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.64);
    final radius = size.width * 0.43;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 4),
      math.pi,
      math.pi,
      true,
      Paint()..color = _inkColor.withValues(alpha: 0.74),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 4),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = _creamColor.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final trackRect = Rect.fromCircle(center: center, radius: radius - 7);
    canvas.drawArc(
      trackRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0x9952646E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round,
    );

    if (fraction > 0.01) {
      final activeColor = fraction > 0.75
          ? _fuelLowColor
          : (fraction > 0.45 ? _coinGoldColor : _gasAccentColor);
      canvas.drawArc(
        trackRect,
        math.pi,
        math.pi * fraction,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round,
      );
    }

    final tickPaint = Paint()
      ..color = _creamColor.withValues(alpha: 0.55)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 8; i++) {
      final a = math.pi + (i / 8) * math.pi;
      final inner = radius - 16;
      final outer = radius - 12;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(a) * inner,
          center.dy + math.sin(a) * inner,
        ),
        Offset(
          center.dx + math.cos(a) * outer,
          center.dy + math.sin(a) * outer,
        ),
        tickPaint,
      );
    }

    final angle = math.pi + fraction * math.pi;
    final needleTip = Offset(
      center.dx + math.cos(angle) * (radius - 13),
      center.dy + math.sin(angle) * (radius - 13),
    );
    canvas.drawLine(
      center,
      needleTip,
      Paint()
        ..color = _fuelLowColor
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 5.5, Paint()..color = _inkColor);
    canvas.drawCircle(center, 3.2, Paint()..color = _coinGoldColor);
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) =>
      (oldDelegate.fraction - fraction).abs() > 0.01;
}

class _DrivingPedals extends StatelessWidget {
  const _DrivingPedals({
    required this.strings,
    required this.gasPressed,
    required this.brakePressed,
    required this.onGasChanged,
    required this.onBrakeChanged,
  });

  final _DrivingStrings strings;
  final bool gasPressed;
  final bool brakePressed;
  final ValueChanged<bool> onGasChanged;
  final ValueChanged<bool> onBrakeChanged;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 14,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _PedalButton(
              key: const Key('brake_pedal'),
              label: strings.brake,
              accentColor: _brakeAccentColor,
              pressed: brakePressed,
              onChanged: onBrakeChanged,
            ),
            _PedalButton(
              key: const Key('gas_pedal'),
              label: strings.gas,
              accentColor: _gasAccentColor,
              pressed: gasPressed,
              onChanged: onGasChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _PedalButton extends StatelessWidget {
  const _PedalButton({
    super.key,
    required this.label,
    required this.accentColor,
    required this.pressed,
    required this.onChanged,
  });

  final String label;
  final Color accentColor;
  final bool pressed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onChanged(true),
      onPointerUp: (_) => onChanged(false),
      onPointerCancel: (_) => onChanged(false),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: pressed ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 70),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          final Matrix4 m = Matrix4.identity()
            ..setEntry(3, 2, 0.0032)
            ..rotateX(-0.58 * t);
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: m,
            child: child,
          );
        },
        child: Container(
          width: 98,
          height: 112,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: pressed ? 0.52 : 0.66),
                const Color(0xFF9EB0B8)
                    .withValues(alpha: pressed ? 0.56 : 0.68),
              ],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(14),
              bottom: Radius.circular(22),
            ),
            border: Border.all(
              color: pressed
                  ? accentColor.withValues(alpha: 0.95)
                  : _inkColor.withValues(alpha: 0.82),
              width: 3.0,
            ),
            boxShadow: [
              BoxShadow(
                color: _inkColor.withValues(alpha: pressed ? 0.25 : 0.42),
                offset: Offset(0, pressed ? 2 : 5),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  height: i == 0 || i == 2 ? 6.5 : 7,
                  decoration: BoxDecoration(
                    color: (i == 0 || i == 2)
                        ? accentColor.withValues(alpha: 0.92)
                        : _inkColor.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _inkColor.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: pressed ? accentColor : _creamColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.strings,
    required this.onResume,
    required this.onRestart,
  });

  final _DrivingStrings strings;
  final VoidCallback onResume;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xB8101B22),
      child: Center(
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _creamColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _inkColor, width: 3.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.pauseTitle,
                style: const TextStyle(
                  color: _inkColor,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.pauseSubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _inkColor, fontSize: 14),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const Key('resume_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2FA14B),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onResume,
                      child: Text(strings.resumeAction),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _inkColor,
                        side: const BorderSide(color: _inkColor, width: 2),
                      ),
                      onPressed: onRestart,
                      child: Text(strings.restartAction),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
