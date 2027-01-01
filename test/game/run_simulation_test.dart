import 'dart:math' as math;
import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/game/run_simulation.dart';
import 'package:hill_climbe/game/run_config.dart';
import 'package:hill_climbe/game/run_state.dart';
import 'package:hill_climbe/game/terrains/dirt_hills.dart';
import 'package:hill_climbe/game/terrains/terrain.dart';
import 'package:hill_climbe/game/vehicles/lightweight_buggy.dart';
import 'package:hill_climbe/model/run_result.dart';

class _FlatTestTerrain extends Terrain {
  const _FlatTestTerrain();

  static const double _sectionLength = 40.0;

  @override
  Vector2 get spawnPosition => Vector2(3.0, -1.2);

  @override
  int sectionIndexAt(double x) => x <= 0 ? 0 : (x / _sectionLength).floor();

  @override
  double surfaceYAt(double x) => 0.0;

  @override
  Body createSectionBody(World world, int index) {
    final startX = index * _sectionLength;
    final chain = ChainShape()
      ..createChain([Vector2(0, 0), Vector2(_sectionLength, 0)]);
    return world.createBody(
      BodyDef(position: Vector2(startX, 0), userData: DirtHills.definition),
    )..createFixture(
      FixtureDef(chain, friction: DirtHills.definition.surfaceGrip),
    );
  }

  @override
  void renderSection(Canvas canvas, int index) {}
}

void _stepDuration(
  RunSimulation simulation,
  double totalSeconds, {
  double frameDt = 1.0 / 60.0,
}) {
  final steps = (totalSeconds / frameDt).round();
  for (var i = 0; i < steps; i++) {
    simulation.update(frameDt);
  }
}

RunConfig _flatConfig({
  int initialCoinBalance = 0,
  double maxFuel = 100.0,
  double baseFuelDrainPerSecond = 0.8,
  double throttleFuelDrainPerSecond = 1.8,
  double fuelRefillAmount = 80.0,
  double sustainedRolloverSeconds = 1.2,
  void Function(int value)? onCoinCollected,
  void Function(double amount)? onFuelCollected,
  void Function(RunResult result, RunEndReason reason)? onRunFinished,
}) => RunConfig(
  vehicleId: LightweightBuggy.definition.id,
  terrainId: DirtHills.definition.id,
  vehicleFactory: LightweightBuggy.spawn,
  terrain: const _FlatTestTerrain(),
  initialCoinBalance: initialCoinBalance,
  maxFuel: maxFuel,
  baseFuelDrainPerSecond: baseFuelDrainPerSecond,
  throttleFuelDrainPerSecond: throttleFuelDrainPerSecond,
  fuelRefillAmount: fuelRefillAmount,
  sustainedRolloverSeconds: sustainedRolloverSeconds,
  onCoinCollected: onCoinCollected,
  onFuelCollected: onFuelCollected,
  onRunFinished: onRunFinished,
);

void main() {
  group('RunSimulation', () {
    test('coins remain at their initial height as the bridge moves', () {
      final seed = Iterable<int>.generate(100)
          .firstWhere((seed) => DirtHills(seed: seed).pieceIndexAt(1) == 7);
      final track = DirtHills(seed: seed);
      late Body ground;
      final simulation = RunSimulation(
        RunConfig(
          vehicleId: LightweightBuggy.definition.id,
          terrainId: DirtHills.definition.id,
          terrain: track,
          vehicleFactory: (world, position) {
            ground = world.bodies.singleWhere(
              (body) =>
                  body.bodyType == BodyType.static && body.position.x == 36,
            );
            return LightweightBuggy.spawn(world, position);
          },
        ),
      );
      addTearDown(simulation.dispose);
      final pickups = simulation.activePickups
          .where((item) => item.position.x > 44 && item.position.x < 64)
          .toList();
      expect(pickups, isNotEmpty);
      final before = [for (final item in pickups) item.position.y];
      final initialDeckHeights = [
        for (final item in pickups)
          track.pickupSurfaceYAt(item.position.x, ground),
      ];
      _stepDuration(simulation, 0.5);
      var largestMove = 0.0;
      for (var i = 0; i < pickups.length; i++) {
        final item = pickups[i];
        final offset = item.type == PickupType.fuel ? 0.82 : 0.72;
        final deck = track.pickupSurfaceYAt(item.position.x, ground);
        expect(before[i], closeTo(initialDeckHeights[i] - offset, 0.04));
        expect(item.position.y, before[i]);
        largestMove = math.max(
          largestMove,
          (deck - initialDeckHeights[i]).abs(),
        );
      }
      expect(largestMove, greaterThan(0.005));
    });

    test('accelerates forward on gas and slows down on brake', () {
      final simulation = RunSimulation(_flatConfig());
      addTearDown(simulation.dispose);

      _stepDuration(simulation, 0.6);

      simulation.setInput(const ControlInput(gas: true));
      _stepDuration(simulation, 2.5);

      final speedAfterGas = simulation.vehicle.linearVelocity.x;
      final distanceAfterGas = simulation.distanceMeters;
      expect(speedAfterGas, greaterThan(4.0));
      expect(distanceAfterGas, greaterThan(5.0));

      simulation.setInput(const ControlInput(brake: true));
      _stepDuration(simulation, 1.0);

      expect(simulation.vehicle.linearVelocity.x, lessThan(speedAfterGas));
    });

    test('produces consistent results across 30, 55, 60, and 120 FPS', () {
      RunSnapshot runAtFps(double fps) {
        final sim = RunSimulation(RunConfig.starter(terrainSeed: 42));
        addTearDown(sim.dispose);

        sim.setInput(const ControlInput(gas: true));
        _stepDuration(sim, 3.0, frameDt: 1.0 / fps);
        return sim.snapshot;
      }

      final at30 = runAtFps(30);
      final at55 = runAtFps(55);
      final at60 = runAtFps(60);
      final at120 = runAtFps(120);

      expect(at30.distanceMeters, closeTo(at60.distanceMeters, 0.25));
      expect(at55.distanceMeters, closeTo(at60.distanceMeters, 0.25));
      expect(at120.distanceMeters, closeTo(at60.distanceMeters, 0.25));
      expect(at30.fuel, closeTo(at60.fuel, 0.2));
      expect(at55.fuel, closeTo(at60.fuel, 0.2));
      expect(at120.fuel, closeTo(at60.fuel, 0.2));
    });

    test(
      'drains fuel slowly at idle, faster on gas, and ends on outOfFuel',
      () {
        RunResult? finishedResult;
        RunEndReason? finishedReason;

        final simulation = RunSimulation(
          _flatConfig(
            maxFuel: 10.0,
            baseFuelDrainPerSecond: 1.0,
            throttleFuelDrainPerSecond: 4.0,
            onRunFinished: (result, reason) {
              finishedResult = result;
              finishedReason = reason;
            },
          ),
        );
        addTearDown(simulation.dispose);

        // Without gas, fuel drains slowly at the idle rate.
        _stepDuration(simulation, 2.0);
        expect(simulation.fuel, closeTo(8.0, 0.1));
        expect(simulation.status, RunStatus.running);

        // Holding gas drains fuel faster and ends the run.
        simulation.setInput(const ControlInput(gas: true));
        _stepDuration(simulation, 2.0);

        expect(simulation.status, RunStatus.finished);
        expect(simulation.endReason, RunEndReason.outOfFuel);
        expect(finishedReason, RunEndReason.outOfFuel);
        expect(finishedResult, isNotNull);
        expect(finishedResult!.vehicle, LightweightBuggy.definition.id);
        expect(finishedResult!.terrain, DirtHills.definition.id);
      },
    );

    test('collects coins and fuel along the track', () {
      var callbackCoins = 0;
      var fuelRefills = 0;

      final simulation = RunSimulation(
        _flatConfig(
          initialCoinBalance: 40,
          maxFuel: 100.0,
          baseFuelDrainPerSecond: 0.8,
          throttleFuelDrainPerSecond: 1.8,
          fuelRefillAmount: 80.0,
          onCoinCollected: (value) => callbackCoins += value,
          onFuelCollected: (_) => fuelRefills++,
        ),
      );
      addTearDown(simulation.dispose);

      simulation.setInput(const ControlInput(gas: true));
      _stepDuration(simulation, 3.0);

      expect(simulation.coinsEarned, greaterThan(0));
      expect(callbackCoins, simulation.coinsEarned);
      expect(simulation.coinBalance, 40 + simulation.coinsEarned);

      // Drive past the first fuel canister at startX + 180m and verify refill.
      _stepDuration(simulation, 12.0);
      expect(simulation.status, RunStatus.running);
      expect(fuelRefills, greaterThan(0));
      expect(simulation.fuel, greaterThan(60.0));
    });

    test('brief midair rotation does not end run, but sustained rollover does', () {
      final simulation = RunSimulation(
        _flatConfig(maxFuel: 500.0, sustainedRolloverSeconds: 1.2),
      );
      addTearDown(simulation.dispose);

      final buggy = simulation.vehicle as LightweightBuggy;

      // Put the buggy high in the air, inverted, falling quickly (midair flip).
      buggy.chassis.setTransform(Vector2(3.0, -25.0), math.pi);
      buggy.chassis.linearVelocity = Vector2(0.0, 5.0);
      for (final wheel in buggy.wheels) {
        wheel.setTransform(Vector2(3.0, -25.0), math.pi);
        wheel.linearVelocity = Vector2(0.0, 5.0);
      }
      _stepDuration(simulation, 0.5);

      expect(simulation.status, RunStatus.running);

      // Now place the buggy upside down resting on the ground for > 1.2s.
      buggy.chassis.setTransform(Vector2(3.0, -0.6), math.pi);
      buggy.chassis.linearVelocity = Vector2.zero();
      buggy.chassis.angularVelocity = 0.0;
      for (final wheel in buggy.wheels) {
        wheel.setTransform(Vector2(3.0, -1.0), math.pi);
        wheel.linearVelocity = Vector2.zero();
        wheel.angularVelocity = 0.0;
      }
      _stepDuration(simulation, 1.8);

      expect(simulation.status, RunStatus.finished);
      expect(simulation.endReason, RunEndReason.rollover);
    });

    test(
      'pause, resume, and restart preserve coin balance and reset run state',
      () {
        final simulation = RunSimulation(_flatConfig(initialCoinBalance: 25));
        addTearDown(simulation.dispose);

        simulation.setInput(const ControlInput(gas: true));
        _stepDuration(simulation, 3.0);

        final distanceBeforePause = simulation.distanceMeters;
        final fuelBeforePause = simulation.fuel;
        expect(distanceBeforePause, greaterThan(5.0));
        expect(simulation.coinsEarned, greaterThan(0));

        simulation.pause();
        _stepDuration(simulation, 1.0);
        expect(simulation.status, RunStatus.paused);
        expect(simulation.distanceMeters, distanceBeforePause);
        expect(simulation.fuel, fuelBeforePause);

        simulation.resume();
        _stepDuration(simulation, 0.5);
        expect(simulation.status, RunStatus.running);
        expect(simulation.distanceMeters, greaterThan(distanceBeforePause));

        final balanceBeforeRestart = simulation.coinBalance;
        simulation.restart();
        expect(simulation.status, RunStatus.running);
        expect(simulation.input.gas, isFalse);
        expect(simulation.input.brake, isFalse);
        expect(simulation.distanceMeters, 0.0);
        expect(simulation.coinsEarned, 0);
        expect(simulation.fuel, simulation.config.maxFuel);
        expect(simulation.coinBalance, balanceBeforeRestart);
      },
    );
  });
}
