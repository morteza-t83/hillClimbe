import 'dart:math' as math;

import 'package:flame_forge2d/flame_forge2d.dart';

import '../model/run_result.dart';
import '../model/terrain.dart';
import '../model/vehicle.dart';
import 'run_state.dart';
import 'terrains/dirt_hills.dart';
import 'terrains/terrain.dart';
import 'vehicles/lightweight_buggy.dart';
import 'vehicles/vehicle.dart';

typedef VehicleFactory = Vehicle Function(World world, Vector2 position);

class RunConfig {
  const RunConfig({
    required this.vehicleId,
    required this.terrainId,
    required this.vehicleFactory,
    required this.terrain,
    this.terrainFactory,
    this.gravityY = 8.5,
    this.initialCoinBalance = 0,
    this.maxFuel = 100.0,
    this.baseFuelDrainPerSecond = 1.2,
    this.throttleFuelDrainPerSecond = 2.6,
    this.fuelRefillAmount = 75.0,
    this.coinValue = 1,
    this.sustainedRolloverSeconds = 1.2,
    this.onCoinCollected,
    this.onFuelCollected,
    this.onRunFinished,
  });

  factory RunConfig.starter({
    int initialCoinBalance = 0,
    int? terrainSeed,
    void Function(int value)? onCoinCollected,
    void Function(double amount)? onFuelCollected,
    void Function(RunResult result, RunEndReason reason)? onRunFinished,
  }) => RunConfig(
    vehicleId: LightweightBuggy.definition.id,
    terrainId: DirtHills.definition.id,
    vehicleFactory: LightweightBuggy.spawn,
    terrain: const DirtHills(),
    terrainFactory: () =>
        DirtHills(seed: terrainSeed ?? _terrainRandom.nextInt(1 << 31)),
    initialCoinBalance: initialCoinBalance,
    onCoinCollected: onCoinCollected,
    onFuelCollected: onFuelCollected,
    onRunFinished: onRunFinished,
  );

  final VehicleId vehicleId;
  final TerrainId terrainId;
  final VehicleFactory vehicleFactory;
  static final _terrainRandom = math.Random();

  final Terrain terrain;
  final Terrain Function()? terrainFactory;
  final double gravityY;
  final int initialCoinBalance;
  final double maxFuel;
  final double baseFuelDrainPerSecond;
  final double throttleFuelDrainPerSecond;
  final double fuelRefillAmount;
  final int coinValue;
  final double sustainedRolloverSeconds;
  final void Function(int value)? onCoinCollected;
  final void Function(double amount)? onFuelCollected;
  final void Function(RunResult result, RunEndReason reason)? onRunFinished;
}
