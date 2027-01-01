import 'dart:math' as math;
import 'dart:ui' show Canvas;

import 'package:flame_forge2d/flame_forge2d.dart';

import '../model/run_result.dart';
import 'run_config.dart';
import 'run_state.dart';
import 'terrains/terrain.dart';
import 'vehicles/vehicle.dart';

class RunSimulation {
  RunSimulation(this.config) : _coinBalance = config.initialCoinBalance {
    _initializeRun();
  }

  static const double fixedTimeStep = 1.0 / 60.0;
  static const double maxFrameDelta = 0.05;
  static const int _sectionsBehind = 1;
  static const int _sectionsAhead = 3;
  static const double _pickupSlotSpacing = 6.0;
  static const int _fuelEveryNSlots = 20;
  static const double _pickupCollectionRadius = 1.35;

  final RunConfig config;

  late World _world;
  late Vehicle _vehicle;
  final Map<int, Body> _loadedSections = {};
  late Terrain _terrain;

  void renderTrack(Canvas canvas) {
    for (final index in loadedSectionIndices) {
      _terrain.renderLoadedSection(canvas, index, _loadedSections[index]!);
    }
  }

  final Map<int, PickupItem> _pickupsBySlot = {};
  final Set<String> _collectedPickupIds = {};

  ControlInput _input = const ControlInput();
  RunStatus _status = RunStatus.running;
  RunEndReason? _endReason;
  RunResult? _result;

  double _accumulator = 0.0;
  double _startX = 0.0;
  double _maxX = 0.0;
  double _fuel = 0.0;
  double _rolloverTimer = 0.0;
  int _coinsEarned = 0;
  int _coinBalance;
  bool _disposed = false;
  Vector2 _currentPosition = Vector2.zero();

  World get world => _world;
  Vehicle get vehicle => _vehicle;
  RunStatus get status => _status;
  RunEndReason? get endReason => _endReason;
  RunResult? get result => _result;
  ControlInput get input => _input;
  int get coinBalance => _coinBalance;
  int get coinsEarned => _coinsEarned;
  double get fuel => _fuel;
  double get distanceMeters => math.max(0.0, _maxX - _startX);

  List<int> get loadedSectionIndices {
    final indices = _loadedSections.keys.toList()..sort();
    return indices;
  }

  Iterable<PickupItem> get activePickups sync* {
    for (final item in _pickupsBySlot.values) {
      if (!item.collected) {
        yield item;
      }
    }
  }

  RunSnapshot get snapshot => RunSnapshot(
    status: _status,
    distanceMeters: distanceMeters,
    fuel: _fuel,
    maxFuel: config.maxFuel,
    speedMetersPerSecond: _vehicle.linearVelocity.length,
    coinsEarned: _coinsEarned,
    coinBalance: _coinBalance,
    rolloverProgress: config.sustainedRolloverSeconds <= 0
        ? 0.0
        : (_rolloverTimer / config.sustainedRolloverSeconds).clamp(0.0, 1.0),
    endReason: _endReason,
    result: _result,
  );

  void setInput(ControlInput input) {
    _input = input;
  }

  void pause() {
    if (_status == RunStatus.running) {
      _status = RunStatus.paused;
    }
  }

  void resume() {
    if (_status == RunStatus.paused) {
      _status = RunStatus.running;
    }
  }

  void restart() {
    _cleanupWorldBodies();
    _initializeRun();
  }

  void update(double dt) {
    if (_disposed || _status != RunStatus.running || dt <= 0) {
      return;
    }

    var clampedDt = math.min(dt, maxFrameDelta);
    // Snap near-vsync frame deltas (e.g. 15.5–17.8 ms on 60 Hz displays) to an
    // exact fixed step so the accumulator never alternates between 0 and 2 steps.
    if ((clampedDt - fixedTimeStep).abs() < 0.0018) {
      clampedDt = fixedTimeStep;
    } else if ((clampedDt - fixedTimeStep * 2).abs() < 0.0025) {
      clampedDt = fixedTimeStep * 2;
    }
    _accumulator += clampedDt;

    while (_accumulator >= fixedTimeStep - 1e-6 &&
        _status == RunStatus.running) {
      _stepFixed(fixedTimeStep);
      _accumulator = math.max(0.0, _accumulator - fixedTimeStep);
    }
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _cleanupWorldBodies();
  }

  void _initializeRun() {
    _terrain = config.terrainFactory?.call() ?? config.terrain;
    _world = World(Vector2(0.0, config.gravityY));
    _loadedSections.clear();
    _pickupsBySlot.clear();
    _collectedPickupIds.clear();

    _status = RunStatus.running;
    _endReason = null;
    _result = null;
    _accumulator = 0.0;
    _fuel = config.maxFuel;
    _rolloverTimer = 0.0;
    _coinsEarned = 0;

    final spawnPosition = _terrain.spawnPosition;
    _startX = spawnPosition.x;
    _maxX = spawnPosition.x;

    // Load starting sections before spawning the vehicle.
    _syncTerrainSections(spawnPosition.x);
    _vehicle = config.vehicleFactory(_world, spawnPosition);
    _currentPosition = _vehicle.position;
    _syncPickups(spawnPosition.x);
  }

  void _cleanupWorldBodies() {
    _vehicle.removeFrom(_world);
    for (final body in _loadedSections.values) {
      _terrain.destroySectionBody(_world, body);
    }
    _loadedSections.clear();
    _pickupsBySlot.clear();
  }

  void _stepFixed(double dt) {
    _vehicle.setDriveInput(
      accelerator: _input.gas ? 1.0 : 0.0,
      brake: _input.brake ? 1.0 : 0.0,
    );

    _world.stepDt(dt);

    _currentPosition = _vehicle.position;

    _syncTerrainSections(_currentPosition.x);
    _syncPickups(_currentPosition.x);
    _collectOverlappingPickups();
    _updateProgressAndFuel(dt);
    if (_status != RunStatus.running) {
      return;
    }

    if (_currentPosition.y > _terrain.surfaceYAt(_currentPosition.x) + 6) {
      _finishRun(RunEndReason.fellOffTrack);
      return;
    }

    _updateRolloverCheck(dt);
    if (_status != RunStatus.running) {
      return;
    }
  }

  void _collectOverlappingPickups() {
    final pos = _currentPosition;
    for (final item in _pickupsBySlot.values) {
      if (item.collected) {
        continue;
      }
      final dx = pos.x - item.position.x;
      final dy = pos.y - item.position.y;
      final threshold = _pickupCollectionRadius + item.radius;
      if (dx * dx + dy * dy <= threshold * threshold) {
        item.collected = true;
        _collectedPickupIds.add(item.id);
        switch (item.type) {
          case PickupType.coin:
            _coinsEarned += config.coinValue;
            _coinBalance += config.coinValue;
            config.onCoinCollected?.call(config.coinValue);
          case PickupType.fuel:
            _fuel = math.min(config.maxFuel, _fuel + config.fuelRefillAmount);
            config.onFuelCollected?.call(config.fuelRefillAmount);
        }
      }
    }
  }

  void _updateProgressAndFuel(double dt) {
    if (_currentPosition.x > _maxX) {
      _maxX = _currentPosition.x;
    }

    final drainRate =
        config.baseFuelDrainPerSecond +
        (_input.gas ? config.throttleFuelDrainPerSecond : 0.0);
    _fuel = math.max(0.0, _fuel - drainRate * dt);

    if (_fuel <= 0.0) {
      _finishRun(RunEndReason.outOfFuel);
    }
  }

  void _updateRolloverCheck(double dt) {
    final upY = math.cos(_vehicle.angle);
    final isUpsideDown = upY < -0.25;
    final isSettledOrGrounded =
        _vehicle.chassisTouchesTrack || _vehicle.linearVelocity.y.abs() < 1.5;

    if (isUpsideDown && isSettledOrGrounded) {
      _rolloverTimer += dt;
      if (_rolloverTimer >= config.sustainedRolloverSeconds) {
        _finishRun(RunEndReason.rollover);
      }
    } else {
      _rolloverTimer = 0.0;
    }
  }

  void _finishRun(RunEndReason reason) {
    if (_status == RunStatus.finished) {
      return;
    }
    _status = RunStatus.finished;
    _endReason = reason;
    _vehicle.setDriveInput(accelerator: 0.0, brake: 0.0);

    final runResult = RunResult(
      vehicle: config.vehicleId,
      terrain: config.terrainId,
      distanceMeters: distanceMeters,
      coinsEarned: _coinsEarned,
    );
    _result = runResult;
    config.onRunFinished?.call(runResult, reason);
  }

  void _syncTerrainSections(double vehicleX) {
    final currentIndex = _terrain.sectionIndexAt(vehicleX);
    final minIndex = math.max(0, currentIndex - _sectionsBehind);
    final maxIndex = currentIndex + _sectionsAhead;

    for (var idx = minIndex; idx <= maxIndex; idx++) {
      if (!_loadedSections.containsKey(idx)) {
        _loadedSections[idx] = _terrain.createSectionBody(_world, idx);
      }
    }

    final toUnload = [
      for (final idx in _loadedSections.keys)
        if (idx < minIndex || idx > maxIndex) idx,
    ];
    for (final idx in toUnload) {
      final body = _loadedSections.remove(idx);
      if (body != null) {
        _terrain.destroySectionBody(_world, body);
      }
    }
  }

  void _syncPickups(double vehicleX) {
    final minX = math.max(_startX + 8.0, vehicleX - 24.0);
    final maxX = vehicleX + 72.0;
    final minSlot = math.max(
      1,
      ((minX - _startX) / _pickupSlotSpacing).floor(),
    );
    final maxSlot = ((maxX - _startX) / _pickupSlotSpacing).ceil();

    for (var slot = minSlot; slot <= maxSlot; slot++) {
      final existing = _pickupsBySlot[slot];
      if (existing?.collected ?? false) continue;
      final x = _startX + slot * _pickupSlotSpacing;
      final isFuel = slot % _fuelEveryNSlots == 0;
      final clearance = isFuel ? 1.25 : 1.1;
      final ground = _loadedSections[_terrain.sectionIndexAt(x)];
      final y = _terrain.pickupSurfaceYAt(x, ground) - clearance;
      if (existing != null) {
        existing.position.y = y;
        continue;
      }
      final id = '${isFuel ? 'fuel' : 'coin'}_$slot';
      _pickupsBySlot[slot] = PickupItem(
        id: id,
        type: isFuel ? PickupType.fuel : PickupType.coin,
        position: Vector2(x, y),
        radius: isFuel ? 0.52 : 0.42,
        collected: _collectedPickupIds.contains(id),
      );
    }

    _pickupsBySlot.removeWhere((slot, _) => slot < minSlot || slot > maxSlot);
  }
}
