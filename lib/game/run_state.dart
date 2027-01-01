import 'package:flame_forge2d/flame_forge2d.dart';

import '../model/run_result.dart';

enum RunStatus { running, paused, finished }

enum RunEndReason { rollover, outOfFuel, fellOffTrack }

enum PickupType { coin, fuel }

class ControlInput {
  const ControlInput({this.gas = false, this.brake = false});

  final bool gas;
  final bool brake;

  ControlInput copyWith({bool? gas, bool? brake}) =>
      ControlInput(gas: gas ?? this.gas, brake: brake ?? this.brake);
}

class PickupItem {
  PickupItem({
    required this.id,
    required this.type,
    required this.position,
    required this.radius,
    this.collected = false,
  });

  final String id;
  final PickupType type;
  final Vector2 position;
  final double radius;
  bool collected;
}

class RunSnapshot {
  const RunSnapshot({
    required this.status,
    required this.distanceMeters,
    required this.fuel,
    required this.maxFuel,
    required this.speedMetersPerSecond,
    required this.coinsEarned,
    required this.coinBalance,
    required this.rolloverProgress,
    this.endReason,
    this.result,
  });

  final RunStatus status;
  final double distanceMeters;
  final double fuel;
  final double maxFuel;
  final double speedMetersPerSecond;
  final int coinsEarned;
  final int coinBalance;
  final double rolloverProgress;
  final RunEndReason? endReason;
  final RunResult? result;

  double get fuelFraction => maxFuel <= 0 ? 0 : (fuel / maxFuel).clamp(0, 1);
}
