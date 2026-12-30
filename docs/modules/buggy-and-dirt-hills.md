# Lightweight buggy and dirt hills

The starter pair lives in `lib/game/vehicles/lightweight_buggy.dart` and `lib/game/terrains/dirt_hills.dart`. The buggy has a lightweight chassis, two driven wheel joints with spring suspension, and moderate tire grip. The dirt has standard surface grip and a fixed sequence of four handcrafted 36 m sections that repeats for the rest of the run. The starter tuning can be adjusted when the other vehicles and terrains are ready for comparison.

## Temporary visual preview

Set `ENABLE_PREVIEW=true` in the root `.env` and run `flutter run`. Use the left and right arrows to inspect each section with the parked buggy. Set the flag to `false` or remove the flag line to open the normal app. See `.env.example` for the default. Rerun `flutter run` after editing the flag. Flutter bundles `.env` with the app, so use it only for public configuration.

## Shared scene integration (ticket 02)

The scene works with [`Vehicle`](../../lib/game/vehicles/vehicle.dart) and [`Terrain`](../../lib/game/terrains/terrain.dart). For the starter pair, supply `LightweightBuggy.spawn` as the vehicle factory and `DirtHills()` as the terrain. Both use the scene's `Forge2DWorld.physicsWorld`. Positions are in meters, with positive x to the right and positive y down.

1. **Create and load bodies.** Load the starting section before spawning the vehicle at `terrain.spawnPosition`. Use `terrain.sectionIndexAt(vehicle.position.x)` to find nearby sections. Load ahead and retain sections the vehicle may roll back onto. The terrain creates and tags each collision body through `terrain.createSectionBody(world, index)`. The scene keeps one returned body per loaded index and destroys it when that section unloads. The vehicle owns its chassis, wheels, and joints. The scene calls `vehicle.removeFrom(world)` once when disposing of the vehicle and uses a fresh vehicle on restart. Create and remove bodies outside physics steps and contact callbacks.
2. **Apply inputs before stepping.** Pass changed accelerator and brake values in the 0–1 range to `vehicle.setDriveInput` before the next physics step. The inputs persist until changed. Brake takes priority, and releasing both inputs lets the vehicle coast. The scene advances the world once per simulation tick.
3. **Read contacts after stepping.** Read `groundedWheelCount` and `chassisTouchesTrack` after each step and before unloading bodies. A track contact must be touching and solid, with the track body tagged by a `TerrainDefinition`. Sensors such as pickups are ignored. Use the vehicle's position, linear velocity, and angle for the camera and run state.
4. **Draw in world coordinates.** Call `terrain.renderSection(canvas, index)` for each loaded section, then call `vehicle.render(canvas)`. Dirt Hills uses the same points for the drawn outline and the collision chain.

## Dependencies and visuals

`flame_forge2d` provides the Flame world and the Forge2D bodies, joints, and contacts. This implementation uses the MIT-licensed 0.19 bridge and its Dart-based physics API. The buggy and dirt visuals are original Canvas drawings covered by the repository license. [Flame–Forge2D package](https://pub.dev/packages/flame_forge2d/versions/0.19.3%2B7)

Run `flutter test test/game/buggy_dirt_hills_test.dart` to verify landing, wheel contact, body cleanup, deterministic section geometry, and driving through the full cycle in a `Forge2DWorld`. The tests also check the buggy's powered speed and braking on level ground at 30, 60, and 120 physics updates per second.
