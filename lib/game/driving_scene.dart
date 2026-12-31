import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'run_config.dart';
import 'run_simulation.dart';
import 'run_state.dart';

class DrivingScene extends FlameGame {
  DrivingScene({required RunConfig config})
    : simulation = RunSimulation(config),
      snapshotNotifier = ValueNotifier<RunSnapshot>(
        RunSnapshot(
          status: RunStatus.running,
          distanceMeters: 0,
          fuel: config.maxFuel,
          maxFuel: config.maxFuel,
          speedMetersPerSecond: 0,
          coinsEarned: 0,
          coinBalance: config.initialCoinBalance,
          rolloverProgress: 0,
        ),
      ) {
    _syncCameraToVehicle();
    snapshotNotifier.value = simulation.snapshot;
  }

  static const double pixelsPerMeter = 33.0;
  static const double _cameraOffsetX = 3.2;
  static const double _cameraOffsetY = -1.0;

  final RunSimulation simulation;
  final ValueNotifier<RunSnapshot> snapshotNotifier;

  double _cameraX = 0.0;
  double _cameraY = -1.5;
  double _hudSyncTimer = 0.0;
  bool _hasRenderedFirstFrame = false;
  RunStatus _lastPublishedStatus = RunStatus.running;
  int _lastPublishedCoinBalance = -1;

  double _cachedSkyWidth = -1.0;
  double _cachedSkyHeight = -1.0;
  final Paint _skyPaint = Paint();
  Path? _farRidgePath;
  Path? _midRidgePath;
  static const double _farRidgeWave = 360.0;
  static const double _midRidgeWave = 260.0;

  static final Paint _sunGlowPaint = Paint()..color = const Color(0x4DFFE08A);
  static final Paint _sunPaint = Paint()..color = const Color(0xFFFFE08A);
  static final Paint _cloudPaint = Paint()..color = const Color(0xE6FFFFFF);
  static final Paint _farHillPaint = Paint()..color = const Color(0x66A56A3E);
  static final Paint _midHillPaint = Paint()..color = const Color(0x888A5531);

  static final Paint _coinOuterPaint = Paint()..color = const Color(0xFFA86400);
  static final Paint _coinBodyPaint = Paint()..color = const Color(0xFFFFC62E);
  static final Paint _coinInnerPaint = Paint()..color = const Color(0xFFF0A61C);
  static final Paint _coinShinePaint = Paint()
    ..color = const Color(0xFFFFF7D6)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.06
    ..strokeCap = StrokeCap.round;

  static final Paint _inkStrokePaint = Paint()
    ..color = const Color(0xFF1B2A33)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.07;
  static final Paint _fuelBodyPaint = Paint()..color = const Color(0xFFD23F1D);
  static final Paint _fuelStripePaint = Paint()
    ..color = const Color(0xFFFFF4DA);
  static final Paint _fuelCapPaint = Paint()..color = const Color(0xFFFFC62E);

  void _syncCameraToVehicle() {
    final pos = simulation.vehicle.position;
    _cameraX = pos.x + _cameraOffsetX;
    _cameraY = pos.y + _cameraOffsetY;
  }

  void setInput(ControlInput input) {
    simulation.setInput(input);
  }

  void pauseRun() {
    simulation.pause();
    _publishSnapshot(force: true);
  }

  void resumeRun() {
    simulation.resume();
    _publishSnapshot(force: true);
  }

  void restartRun() {
    simulation.restart();
    _syncCameraToVehicle();
    _publishSnapshot(force: true);
  }

  void _publishSnapshot({bool force = false}) {
    final currentStatus = simulation.status;
    final currentCoins = simulation.coinBalance;
    if (force ||
        currentStatus != _lastPublishedStatus ||
        currentCoins != _lastPublishedCoinBalance ||
        _hudSyncTimer >= 0.10) {
      _hudSyncTimer = 0.0;
      _lastPublishedStatus = currentStatus;
      _lastPublishedCoinBalance = currentCoins;
      snapshotNotifier.value = simulation.snapshot;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!hasLayout || size.x <= 0 || size.y <= 0) {
      return;
    }

    final effectiveDt = _hasRenderedFirstFrame
        ? dt
        : math.min(dt, RunSimulation.fixedTimeStep);
    _hasRenderedFirstFrame = true;

    simulation.update(effectiveDt);
    _syncCameraToVehicle();

    _hudSyncTimer += effectiveDt;
    _publishSnapshot();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    _renderBackdrop(canvas);

    // Draw in world meters (positive x right, positive y down), matching
    // Terrain.renderSection and Vehicle.render contracts.
    canvas.save();
    canvas.translate(
      size.x * 0.34 - _cameraX * pixelsPerMeter,
      size.y * 0.62 - _cameraY * pixelsPerMeter,
    );
    canvas.scale(pixelsPerMeter);

    for (final index in simulation.loadedSectionIndices) {
      simulation.config.terrain.renderSection(canvas, index);
    }

    _renderPickups(canvas);
    simulation.vehicle.render(canvas);

    canvas.restore();
  }

  void _renderBackdrop(Canvas canvas) {
    if ((_cachedSkyHeight != size.y || _cachedSkyWidth != size.x) &&
        size.x > 0 &&
        size.y > 0) {
      _cachedSkyWidth = size.x;
      _cachedSkyHeight = size.y;
      _skyPaint.shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6FC3E0), Color(0xFFD8F0EA)],
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
      _farRidgePath = _buildParallaxRidgePath(
        baseY: size.y * 0.66,
        amplitude: 34,
        wavelength: _farRidgeWave,
      );
      _midRidgePath = _buildParallaxRidgePath(
        baseY: size.y * 0.76,
        amplitude: 24,
        wavelength: _midRidgeWave,
      );
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), _skyPaint);

    // Warm sun in upper right.
    final sunCenter = Offset(size.x * 0.80, size.y * 0.22);
    canvas.drawCircle(sunCenter, 46, _sunGlowPaint);
    canvas.drawCircle(sunCenter, 30, _sunPaint);

    // Soft parallax clouds.
    final cloudSpan = math.max(size.x + 240.0, 960.0);
    final cloudShift = (_cameraX * 4.0) % cloudSpan;
    _drawCloud(
      canvas,
      Offset(_wrapX(140 - cloudShift, cloudSpan), size.y * 0.19),
      1.0,
    );
    _drawCloud(
      canvas,
      Offset(_wrapX(480 - cloudShift, cloudSpan), size.y * 0.13),
      0.78,
    );
    _drawCloud(
      canvas,
      Offset(_wrapX(790 - cloudShift, cloudSpan), size.y * 0.25),
      0.9,
    );

    // Distant continuous parallax hill silhouettes grounded to the screen bottom.
    if (_farRidgePath case final farPath?) {
      final offset = -((_cameraX * 7.0) % _farRidgeWave);
      canvas.save();
      canvas.translate(offset, 0);
      canvas.drawPath(farPath, _farHillPaint);
      canvas.restore();
    }
    if (_midRidgePath case final midPath?) {
      final offset = -((_cameraX * 13.0) % _midRidgeWave);
      canvas.save();
      canvas.translate(offset, 0);
      canvas.drawPath(midPath, _midHillPaint);
      canvas.restore();
    }
  }

  Path _buildParallaxRidgePath({
    required double baseY,
    required double amplitude,
    required double wavelength,
  }) {
    final totalWidth = size.x + wavelength * 2;
    const step = 18.0;
    final path = Path()..moveTo(-wavelength, size.y + 40);
    for (var x = -wavelength; x <= totalWidth; x += step) {
      final phase = (x / wavelength) * math.pi * 2;
      final y =
          baseY -
          math.sin(phase) * amplitude -
          math.cos(phase * 2) * (amplitude * 0.28);
      path.lineTo(x, y);
    }
    path
      ..lineTo(totalWidth, size.y + 40)
      ..close();
    return path;
  }

  double _wrapX(double x, double span) {
    var wrapped = x % span;
    if (wrapped < -120) wrapped += span;
    return wrapped - 100;
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final r = 18.0 * scale;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + r * 0.35),
          width: r * 4.6,
          height: r * 1.3,
        ),
        Radius.circular(r * 0.65),
      ),
      _cloudPaint,
    );
    canvas.drawCircle(
      Offset(center.dx - r * 0.9, center.dy),
      r * 0.95,
      _cloudPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + r * 0.2, center.dy - r * 0.25),
      r * 1.25,
      _cloudPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + r * 1.3, center.dy + r * 0.1),
      r * 0.85,
      _cloudPaint,
    );
  }

  void _renderPickups(Canvas canvas) {
    final halfViewMeters = (size.x / pixelsPerMeter) * 0.85 + 4.0;
    final minVisibleX = _cameraX - halfViewMeters;
    final maxVisibleX = _cameraX + halfViewMeters;

    for (final item in simulation.activePickups) {
      if (item.position.x < minVisibleX || item.position.x > maxVisibleX) {
        continue;
      }
      final center = Offset(item.position.x, item.position.y);
      final r = item.radius;

      switch (item.type) {
        case PickupType.coin:
          canvas.drawCircle(center, r * 0.86, _coinOuterPaint);
          canvas.drawCircle(
            Offset(center.dx, center.dy - r * 0.04),
            r * 0.74,
            _coinBodyPaint,
          );
          canvas.drawCircle(center, r * 0.52, _coinInnerPaint);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.58),
            math.pi * 1.12,
            math.pi * 0.42,
            false,
            _coinShinePaint,
          );
        case PickupType.fuel:
          final rect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: r * 1.25, height: r * 1.45),
            const Radius.circular(0.14),
          );
          canvas.drawRRect(rect, _fuelBodyPaint);
          canvas.drawRect(
            Rect.fromCenter(center: center, width: r * 1.18, height: r * 0.36),
            _fuelStripePaint,
          );
          canvas.drawRRect(rect, _inkStrokePaint);
          final capRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(center.dx, center.dy - r * 0.84),
              width: r * 0.52,
              height: r * 0.24,
            ),
            const Radius.circular(0.05),
          );
          canvas.drawRRect(capRect, _fuelCapPaint);
          canvas.drawRRect(capRect, _inkStrokePaint);
      }
    }
  }

  @override
  void onRemove() {
    simulation.dispose();
    snapshotNotifier.dispose();
    super.onRemove();
  }
}
