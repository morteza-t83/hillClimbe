# Lightweight buggy and dirt hills

The starter pair lives in `lib/game/vehicles/lightweight_buggy.dart` and `lib/game/terrains/dirt_hills.dart`. The buggy has a lightweight chassis, two driven wheel joints with spring suspension, and moderate tire grip. The dirt has standard surface grip and a fixed sequence of four handcrafted 36 m sections that repeats for the rest of the run. The starter tuning can be adjusted when the other vehicles and terrains are ready for comparison.

## Temporary visual preview

Set `ENABLE_PREVIEW=true` in the root `.env` and run `flutter run`. Use the left and right arrows to inspect each section with the parked buggy. Set the flag to `false` or remove the flag line to open the normal app. See `.env.example` for the default. Rerun `flutter run` after editing the flag. Flutter bundles `.env` with the app, so use it only for public configuration.

## Shared scene integration (ticket 02)

- Pass the scene's `Forge2DWorld.physicsWorld` to `DirtHills().section(index).createBody(world)`. Section indices start at zero and x increases to the right. Compute the current index with `(x / DirtHills.sectionLength).floor()` and clamp it to zero. Load ahead of the buggy and retain sections it may roll back onto. Keep the returned bodies so the scene can destroy them when a section unloads.
- Mount section zero before calling `LightweightBuggy.spawn(world, track.spawnPosition)`. Coordinates are in world meters with positive y downward. The `chassis` body gives the live position, velocity, and angle for the camera, distance, and run state. Restart by creating a fresh pair. To remove the buggy from an existing world, call `buggy.removeFrom(world)` outside a physics step.
- Pass normalized accelerator and brake values to `buggy.setDriveInput` when they change. Brake takes priority, and releasing both inputs lets the wheels coast. The scene owns the simulation step. After stepping, read `groundedWheelCount` and `chassisTouchesTrack`. These count solid contacts against track bodies tagged with a `TerrainDefinition` and ignore sensors such as pickups.
- In the world-space render pass, draw each active section with `section.render(canvas)` followed by `buggy.render(canvas)`. The track outline uses the same points as the collision chain. The buggy uses the live chassis and wheel transforms and accepts an optional body paint color.

## Dependencies and visuals

`flame_forge2d` provides the Flame world and the Forge2D bodies, joints, and contacts. This implementation uses the MIT-licensed 0.19 bridge and its Dart-based physics API. The buggy and dirt visuals are original Canvas drawings covered by the repository license. [Flame–Forge2D package](https://pub.dev/packages/flame_forge2d/versions/0.19.3%2B7)

Run `flutter test test/game/buggy_dirt_hills_test.dart` to verify landing, wheel contact, deterministic section geometry, and driving through the full cycle in a `Forge2DWorld`. The tests also check the buggy's powered speed and braking on level ground at 30, 60, and 120 physics updates per second.
