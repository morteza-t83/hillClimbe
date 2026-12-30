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

    buggy.setDriveInput(accelerator: 1, brake: 0);
    for (var frame = 0; frame < 130; frame++) {
      world.stepDt(1 / 60);
    }

    expect(buggy.position.x, greaterThan(track.spawnPosition.x + 9));
    expect(buggy.linearVelocity.x, greaterThan(1));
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
      'the buggy reaches its powered speed and brakes at $updatesPerSecond Hz',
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
        buggy.setDriveInput(accelerator: 1, brake: 0);
        for (var frame = 0; frame < 4 * updatesPerSecond; frame++) {
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.linearVelocity.x, closeTo(15, 0.7));

        buggy.setDriveInput(accelerator: 1, brake: 1);
        for (var frame = 0; frame < 1.5 * updatesPerSecond; frame++) {
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.linearVelocity.x.abs(), lessThan(6));
      },
    );
  }

  test('the buggy drives through a repeatable cycle of dirt hills', () {
    const track = DirtHills();
    const Terrain terrain = track;
    const sectionCount = 4;
    final cycleEnd = DirtHills.sectionLength * sectionCount;
    expect(terrain.sectionIndexAt(-1), 0);
    expect(terrain.sectionIndexAt(cycleEnd - 0.1), sectionCount - 1);
    expect(terrain.sectionIndexAt(cycleEnd), sectionCount);
    final profiles = [
      for (var index = 0; index < sectionCount; index++)
        track.section(index).profile,
    ];
    for (var index = 0; index < sectionCount; index++) {
      for (var previous = 0; previous < index; previous++) {
        expect(profiles[index], isNot(orderedEquals(profiles[previous])));
      }
      expect(
        DirtHills().section(index + sectionCount).profile,
        orderedEquals(profiles[index]),
      );
    }

    final sceneWorld = Forge2DWorld();
    for (var index = 0; index <= sectionCount + 2; index++) {
      final section = track.section(index);
      final next = track.section(index + 1);
      expect(
        section.profile.last.translate(section.startX, 0),
        next.profile.first.translate(next.startX, 0),
      );
      terrain.createSectionBody(sceneWorld.physicsWorld, index);
    }
    final Vehicle buggy = LightweightBuggy.spawn(
      sceneWorld.physicsWorld,
      terrain.spawnPosition,
    );
    buggy.setDriveInput(accelerator: 1, brake: 0);
    var groundedFrames = 0;
    for (var frame = 0; frame < 1200; frame++) {
      sceneWorld.update(1 / 60);
      expect(buggy.position.y, lessThan(6));
      if (buggy.groundedWheelCount > 0) {
        groundedFrames++;
      }
      if (buggy.position.x > cycleEnd + 8) {
        break;
      }
    }

    expect(groundedFrames, greaterThan(120));
    expect(buggy.position.x, greaterThan(cycleEnd + 8));
  });
}
