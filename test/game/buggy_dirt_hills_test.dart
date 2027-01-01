import 'dart:math' as math;

import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/game/terrains/dirt_hills.dart';
import 'package:hill_climbe/game/terrains/terrain.dart';
import 'package:hill_climbe/game/vehicles/lightweight_buggy.dart';
import 'package:hill_climbe/game/vehicles/vehicle.dart';

void main() {
  test('the buggy lands on its wheels and drives off the starting area', () {
    final world = World(Vector2(0, 10));
    const Terrain track = DirtHills();
    track.createSectionBody(world, 0);
    final Vehicle buggy = LightweightBuggy.spawn(world, track.spawnPosition);
    expect(buggy.groundedWheelCount, 0);

    for (var frame = 0; frame < 60; frame++) {
      world.stepDt(1 / 60);
    }

    expect(buggy.groundedWheelCount, 2);
    expect(buggy.position.x, closeTo(track.spawnPosition.x, 0.1));
    expect(buggy.angle, closeTo(0, 0.05));

    for (var frame = 0; frame < 160; frame++) {
      buggy.setDriveInput(accelerator: 1, brake: 0);
      world.stepDt(1 / 60);
    }

    expect(buggy.position.x, greaterThan(track.spawnPosition.x + 9));
    expect(buggy.linearVelocity.x, greaterThan(1));
  });

  test('surface heights follow the three waves and valley', () {
    const terrain = DirtHills();
    expect(terrain.surfaceYAt(-1), 0);
    expect(terrain.surfaceYAt(8), closeTo(-0.9, 0.0001));
    expect(terrain.surfaceYAt(17), closeTo(-0.9, 0.0001));
    expect(terrain.surfaceYAt(26), closeTo(-0.9, 0.0001));
    expect(terrain.surfaceYAt(36), 0);
    expect(terrain.surfaceYAt(36 + 18), closeTo(3, 0.0001));
  });

  test('the starting barrier stops a buggy reversing off the track', () {
    final world = World(Vector2(0, 10));
    const Terrain terrain = DirtHills();
    terrain.createSectionBody(world, 0);
    final Vehicle buggy = LightweightBuggy.spawn(world, terrain.spawnPosition);
    for (var frame = 0; frame < 60; frame++) {
      world.stepDt(1 / 60);
    }

    for (var frame = 0; frame < 180; frame++) {
      buggy.setDriveInput(accelerator: 0, brake: 1);
      world.stepDt(1 / 60);
      expect(buggy.position.x, greaterThan(0));
      expect(buggy.position.y, lessThan(0));
    }
    expect(buggy.position.x, lessThan(terrain.spawnPosition.x - 1));
  });

  test('airborne pedals pitch the buggy in opposite directions', () {
    double angleAfterJump({
      required double accelerator,
      required double brake,
    }) {
      final world = World(Vector2(0, 10));
      final Vehicle buggy = LightweightBuggy.spawn(world, Vector2(3, -10));
      for (var frame = 0; frame < 30; frame++) {
        buggy.setDriveInput(accelerator: accelerator, brake: brake);
        world.stepDt(1 / 60);
      }
      expect(buggy.groundedWheelCount, 0);
      return buggy.angle;
    }

    expect(angleAfterJump(accelerator: 1, brake: 0), lessThan(-0.1));
    expect(angleAfterJump(accelerator: 0, brake: 1), greaterThan(0.1));
    expect(angleAfterJump(accelerator: 0, brake: 0), closeTo(0, 0.001));
  });

  test('the scene can unload track and remove the vehicle from its world', () {
    final world = World(Vector2(0, 10));
    const Terrain track = DirtHills();
    final ground = track.createSectionBody(world, 0);
    final Vehicle buggy = LightweightBuggy.spawn(world, track.spawnPosition);

    for (var frame = 0; frame < 60; frame++) {
      world.stepDt(1 / 60);
    }
    expect(buggy.groundedWheelCount, 2);
    expect(buggy.chassisTouchesTrack, isFalse);

    world.destroyBody(ground);
    world.stepDt(1 / 60);
    expect(buggy.groundedWheelCount, 0);
    expect(buggy.chassisTouchesTrack, isFalse);

    buggy.removeFrom(world);
    expect(world.bodies, isEmpty);
    expect(world.joints, isEmpty);
  });

  for (final updatesPerSecond in [30, 60, 120]) {
    test(
      'the buggy accelerates, brakes, and reverses at $updatesPerSecond Hz',
      () {
        final world = World(Vector2(0, 10));
        world
            .createBody(BodyDef(userData: DirtHills.definition))
            .createFixture(
              FixtureDef(
                ChainShape()..createChain([Vector2(0, 0), Vector2(150, 0)]),
                friction: DirtHills.definition.surfaceGrip,
              ),
            );
        final Vehicle buggy = LightweightBuggy.spawn(
          world,
          DirtHills().spawnPosition,
        );
        for (var frame = 0; frame < 4 * updatesPerSecond; frame++) {
          buggy.setDriveInput(accelerator: 1, brake: 0);
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.linearVelocity.x, closeTo(15, 0.7));

        for (var frame = 0; frame < 0.5 * updatesPerSecond; frame++) {
          buggy.setDriveInput(accelerator: 1, brake: 1);
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.linearVelocity.x, inExclusiveRange(0, 14));
        for (var frame = 0; frame < 3 * updatesPerSecond; frame++) {
          buggy.setDriveInput(accelerator: 1, brake: 1);
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.linearVelocity.x, closeTo(-4, 0.5));
      },
    );
  }

  test('seeded groups include all eight pieces and join smoothly', () {
    const track = DirtHills(seed: 42);
    final pieces = List.generate(64, track.pieceIndexAt);
    expect(pieces, List.generate(64, const DirtHills(seed: 42).pieceIndexAt));
    expect(
      pieces,
      isNot(List.generate(64, const DirtHills(seed: 43).pieceIndexAt)),
    );
    for (var index = 0; index < pieces.length; index++) {
      if (index % 8 == 0) {
        expect(
          pieces.skip(index).take(8),
          unorderedEquals(List.generate(8, (i) => i)),
        );
      }
      if (index > 0) {
        expect(pieces[index], isNot(pieces[index - 1]));
        expect(pieces[index] < 6 || pieces[index - 1] < 6, isTrue);
      }
      final endX = (index + 1) * DirtHills.sectionLength;
      expect(track.surfaceYAt(endX - 0.1), 0);
      expect(track.surfaceYAt(endX + 0.1), 0);
    }
  });

  for (final piece in [6, 7]) {
    test('bridge ${piece - 5} moves, supports driving, and unloads', () {
      const track = DirtHills();
      final world = World(Vector2(0, 8.5));
      final ground = track.createSectionBody(world, piece);
      final startX = piece * DirtHills.sectionLength;
      final plank = world.bodies
          .where((body) => body != ground)
          .reduce(
            (a, b) =>
                (a.position.x - startX - 18).abs() <
                    (b.position.x - startX - 18).abs()
                ? a
                : b,
          );
      final buggy = LightweightBuggy.spawn(world, Vector2(startX + 3, -1.2));
      for (var frame = 0; frame < 60; frame++) {
        world.stepDt(1 / 60);
      }
      final unloadedHeight = plank.position.y;
      var deflection = 0.0;
      for (
        var frame = 0;
        frame < 600 && buggy.position.x < startX + 32;
        frame++
      ) {
        buggy.setDriveInput(
          accelerator: buggy.groundedWheelCount > 0 ? 1 : 0,
          brake: 0,
        );
        world.stepDt(1 / 60);
        deflection = math.max(deflection, plank.position.y - unloadedHeight);
      }
      expect(deflection, greaterThan(0.01));
      expect(
        buggy.position.x,
        greaterThanOrEqualTo(startX + 32),
        reason:
            'at ${buggy.position}, angle ${buggy.angle}, speed ${buggy.linearVelocity}, contact ${buggy.groundedWheelCount}',
      );
      buggy.removeFrom(world);
      track.destroySectionBody(world, ground);
      expect(world.bodies, isEmpty);
      expect(world.joints, isEmpty);
    });
  }

  test('the tall hill allows a full flip and a wheel-first landing', () {
    const track = DirtHills();
    final world = World(Vector2(0, 8.5));
    track.createSectionBody(world, 2);
    track.createSectionBody(world, 3);
    final startX = 2 * DirtHills.sectionLength;
    final buggy = LightweightBuggy.spawn(world, Vector2(startX + 1.2, -0.8));
    double? takeoffAngle;
    var fullTurn = false;
    var landed = false;
    for (var frame = 0; frame < 400; frame++) {
      if (buggy.position.x > startX + 21 &&
          buggy.groundedWheelCount == 0 &&
          !buggy.chassisTouchesTrack) {
        takeoffAngle ??= buggy.angle;
      }
      final airborne = takeoffAngle != null;
      final fullTurnAngle = (takeoffAngle ?? 0) - 2 * math.pi;
      if (airborne && buggy.angle <= fullTurnAngle) fullTurn = true;
      if (airborne &&
          (buggy.groundedWheelCount > 0 || buggy.chassisTouchesTrack)) {
        landed = buggy.groundedWheelCount > 0 && !buggy.chassisTouchesTrack;
        break;
      }
      // Counter-pedal close to a full rotation to steady the nose.
      final counter =
          airborne &&
          buggy.angle < fullTurnAngle - 0.03 &&
          buggy.chassis.angularVelocity < -0.6;
      final rotate =
          !airborne || (!fullTurn && buggy.angle >= fullTurnAngle - 0.03);
      buggy.setDriveInput(accelerator: rotate ? 1 : 0, brake: counter ? 1 : 0);
      world.stepDt(1 / 60);
    }
    expect(takeoffAngle, isNotNull);
    expect(
      fullTurn,
      isTrue,
      reason: 'angle ${buggy.angle} at ${buggy.position}',
    );
    expect(landed, isTrue, reason: 'angle ${buggy.angle} at ${buggy.position}');
  });
}
