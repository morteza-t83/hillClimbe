import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/game/terrains/dirt_hills.dart';
import 'package:hill_climbe/game/vehicles/lightweight_buggy.dart';

void main() {
  test('the buggy lands on its wheels and drives off the starting area', () {
    final world = World(Vector2(0, 10));
    const track = DirtHills();
    track.section(0).createBody(world);
    final buggy = LightweightBuggy.spawn(world, track.spawnPosition);
    expect(buggy.groundedWheelCount, 0);

    for (var frame = 0; frame < 60; frame++) {
      world.stepDt(1 / 60);
    }

    expect(buggy.groundedWheelCount, 2);
    expect(buggy.chassis.position.x, closeTo(track.spawnPosition.x, 0.1));

    buggy.setDriveInput(accelerator: 1, brake: 0);
    for (var frame = 0; frame < 130; frame++) {
      world.stepDt(1 / 60);
    }

    expect(buggy.chassis.position.x, greaterThan(track.spawnPosition.x + 9));
    expect(buggy.wheels.first.angularVelocity.abs(), greaterThan(1));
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
        final buggy = LightweightBuggy.spawn(world, DirtHills().spawnPosition);
        buggy.setDriveInput(accelerator: 1, brake: 0);
        for (var frame = 0; frame < 4 * updatesPerSecond; frame++) {
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.chassis.linearVelocity.x, closeTo(15, 0.7));

        buggy.setDriveInput(accelerator: 1, brake: 1);
        for (var frame = 0; frame < 1.5 * updatesPerSecond; frame++) {
          world.stepDt(1 / updatesPerSecond);
        }
        expect(buggy.chassis.linearVelocity.x.abs(), lessThan(6));
      },
    );
  }

  test('the buggy drives through a repeatable cycle of dirt hills', () {
    const track = DirtHills();
    const sectionCount = 4;
    final cycleEnd = DirtHills.sectionLength * sectionCount;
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
      section.createBody(sceneWorld.physicsWorld);
    }
    final buggy = LightweightBuggy.spawn(
      sceneWorld.physicsWorld,
      track.spawnPosition,
    );
    buggy.setDriveInput(accelerator: 1, brake: 0);
    var groundedFrames = 0;
    for (var frame = 0; frame < 1200; frame++) {
      sceneWorld.update(1 / 60);
      expect(buggy.chassis.position.y, lessThan(6));
      if (buggy.groundedWheelCount > 0) {
        groundedFrames++;
      }
      if (buggy.chassis.position.x > cycleEnd + 8) {
        break;
      }
    }

    expect(groundedFrames, greaterThan(120));
    expect(buggy.chassis.position.x, greaterThan(cycleEnd + 8));
  });
}
