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
      final planks = world.bodies.where((body) => body != ground).toList();
      final emptyWorld = World(Vector2(0, 8.5));
      final emptyGround = track.createSectionBody(emptyWorld, piece);
      final emptyPlanks = emptyWorld.bodies
          .where((body) => body != emptyGround)
          .toList();
      var elapsed = 0.0;
      void stepBridges() {
        track.updateSectionPhysics(ground, elapsed, 1 / 60);
        track.updateSectionPhysics(emptyGround, elapsed, 1 / 60);
        world.stepDt(1 / 60);
        emptyWorld.stepDt(1 / 60);
        elapsed += 1 / 60;
      }

      for (var frame = 0; frame < 180; frame++) {
        stepBridges();
      }
      final middlePlank = emptyPlanks[emptyPlanks.length ~/ 2];
      var minHeight = middlePlank.position.y;
      var maxHeight = minHeight;
      for (var frame = 0; frame < 120; frame++) {
        stepBridges();
        minHeight = math.min(minHeight, middlePlank.position.y);
        maxHeight = math.max(maxHeight, middlePlank.position.y);
      }
      expect(maxHeight - minHeight, greaterThan(0.015));
      final buggy = LightweightBuggy.spawn(world, Vector2(startX + 3, -1.2));
      for (var frame = 0; frame < 60; frame++) {
        stepBridges();
      }
      var mostDeflected = 0;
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
        stepBridges();
        for (var i = 0; i < planks.length; i++) {
          final plank = planks[i];
          if ((plank.position.x - buggy.position.x).abs() > 1.5) continue;
          final movement = plank.position.y - emptyPlanks[i].position.y;
          if (movement > deflection) {
            deflection = movement;
            mostDeflected = i;
          }
        }
      }
      expect(
        buggy.position.x,
        greaterThanOrEqualTo(startX + 32),
        reason:
            'at ${buggy.position}, angle ${buggy.angle}, speed ${buggy.linearVelocity}, contact ${buggy.groundedWheelCount}',
      );
      expect(
        deflection,
        inExclusiveRange(math.max(0.06, maxHeight - minHeight), 0.8),
      );
      buggy.removeFrom(world);
      for (var frame = 0; frame < 180; frame++) {
        stepBridges();
      }
      expect(
        planks[mostDeflected].position.y,
        closeTo(emptyPlanks[mostDeflected].position.y, deflection / 2),
      );
      track.destroySectionBody(world, ground);
      track.destroySectionBody(emptyWorld, emptyGround);
      expect(world.bodies, isEmpty);
      expect(world.joints, isEmpty);
    });
  }

  test('a heavier load and the middle of the span increase bridge sag', () {
    double averageDeckHeight(double localX, double density) {
      const track = DirtHills();
      const piece = 7;
      const dt = 1 / 60;
      final world = World(Vector2(0, 8.5));
      final ground = track.createSectionBody(world, piece);
      final x = piece * DirtHills.sectionLength + localX;
      var sum = 0.0;
      for (var frame = 0; frame < 480; frame++) {
        if (frame == 120 && density > 0) {
          final load =
              world.createBody(
                BodyDef(
                  type: BodyType.dynamic,
                  position: Vector2(
                    x,
                    track.pickupSurfaceYAt(x, ground) - 0.36,
                  ),
                ),
              )..createFixture(
                FixtureDef(
                  PolygonShape()..setAsBoxXY(0.45, 0.3),
                  density: density,
                ),
              );
          world.createJoint(
            PrismaticJoint(
              PrismaticJointDef<Body, Body>()
                ..initialize(ground, load, load.position, Vector2(0, 1)),
            ),
          );
        }
        track.updateSectionPhysics(ground, frame * dt, dt);
        world.stepDt(dt);
        if (frame >= 240) sum += track.pickupSurfaceYAt(x, ground);
      }
      return sum / 240;
    }

    final emptyMiddle = averageDeckHeight(18, 0);
    final lightMiddle = averageDeckHeight(18, 3) - emptyMiddle;
    final heavyMiddle = averageDeckHeight(18, 7) - emptyMiddle;
    final heavyNearBank = averageDeckHeight(10, 7) - averageDeckHeight(10, 0);
    expect(heavyMiddle, greaterThan(lightMiddle + 0.015));
    expect(heavyMiddle, greaterThan(heavyNearBank + 0.015));
  });

  test(
    'slower air pitch lets the buggy land wheels first after the tall hill',
    () {
      const track = DirtHills();
      final world = World(Vector2(0, 8.5));
      track.createSectionBody(world, 2);
      track.createSectionBody(world, 3);
      final startX = 2 * DirtHills.sectionLength;
      final buggy = LightweightBuggy.spawn(world, Vector2(startX + 1.2, -0.8));
      double? takeoffAngle;
      var rotation = 0.0;
      var landed = false;
      for (var frame = 0; frame < 400; frame++) {
        if (buggy.position.x > startX + 21 &&
            buggy.groundedWheelCount == 0 &&
            !buggy.chassisTouchesTrack) {
          takeoffAngle ??= buggy.angle;
        }
        final airborne = takeoffAngle != null;
        const landingAngle = -5.7;
        if (takeoffAngle != null) {
          rotation = math.max(rotation, takeoffAngle - buggy.angle);
        }
        if (airborne &&
            (buggy.groundedWheelCount > 0 || buggy.chassisTouchesTrack)) {
          landed = buggy.groundedWheelCount > 0 && !buggy.chassisTouchesTrack;
          break;
        }
        // Counter-pedal as the wheels come back under the buggy.
        final counter =
            airborne &&
            buggy.angle < landingAngle &&
            buggy.chassis.angularVelocity < -0.6;
        final rotate = !airborne || buggy.angle >= landingAngle;
        buggy.setDriveInput(
          accelerator: rotate ? 1 : 0,
          brake: counter ? 1 : 0,
        );
        world.stepDt(1 / 60);
      }
      expect(takeoffAngle, isNotNull);
      expect(
        rotation,
        inExclusiveRange(math.pi, 2 * math.pi),
        reason: 'angle ${buggy.angle} at ${buggy.position}',
      );
      expect(
        landed,
        isTrue,
        reason: 'angle ${buggy.angle} at ${buggy.position}',
      );
    },
  );
}
