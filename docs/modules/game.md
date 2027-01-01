# Game logic and physics

`lib/game/` owns the 2D driving scene, run simulation loop, run lifecycle, pickups, Flame rendering, and driving HUD. It integrates directly with the [`Vehicle`](../../lib/game/vehicles/vehicle.dart) and [`Terrain`](../../lib/game/terrains/terrain.dart) interfaces documented in [Lightweight buggy and dirt hills](buggy-and-dirt-hills.md), and depends only on `lib/model/`.

## Files and responsibilities

- `run_config.dart`: Defines `RunConfig`, accepting a `VehicleFactory`, `Terrain`, typed IDs, initial coin balance, fuel and rollover parameters, and gameplay event callbacks (`onCoinCollected`, `onFuelCollected`, `onRunFinished`). Provides `RunConfig.starter()` for `LightweightBuggy` on `DirtHills`.
- `run_state.dart`: Defines run state types (`RunStatus`, `RunEndReason`, `PickupType`), immutable snapshots and inputs (`RunSnapshot`, `ControlInput`), and mutable active pickup entries (`PickupItem`, whose `collected` flag updates when picked up).
- `run_simulation.dart`: Headless Forge2D simulation (`RunSimulation`) using a 60 Hz fixed timestep accumulator (`1/60` s, clamped frame delta, no `dt` rounding) for consistent behavior across typical frame rates. Loads and unloads `Terrain` section bodies around the vehicle, drives `Vehicle.setDriveInput` once per physics step, places deterministic coin and fuel pickups via `Terrain.surfaceYAt`, and enforces idle + throttle fuel depletion and sustained rollover detection.
- `driving_scene.dart`: Flame `FlameGame` (`DrivingScene`) that steps `RunSimulation`, locks the camera directly to the vehicle position, draws a cached parallax sky and distant hill backdrop matching the `DirtHills` palette, delegates terrain and vehicle drawing in world meters (`Terrain.renderSection` and `Vehicle.render`), renders pickups, and publishes throttled `RunSnapshot` updates.
- `driving_screen.dart`: Standalone Flutter widget (`DrivingScreen`) aligned with the UI mockup palette, inheriting the app's locale and layout direction (Persian RTL and English LTR), featuring semi-transparent 3D-tilting gas/brake pedals, keyboard controls (`A`/`D` or Left/Right arrows, `P`/`Esc` for pause, `R` for restart), fuel/coin/distance HUD, speedometer dial, and pause overlay. Run completion is reported to the app via `RunConfig.onRunFinished` so the app owns result display.

## Integration contract

- **Input**: Pass a `RunConfig` containing the selected `VehicleFactory`, `Terrain`, `VehicleId`, `TerrainId`, current spendable `initialCoinBalance`, and callbacks, plus an optional `DrivingController` to trigger restarts from the app.
- **Events**: `onCoinCollected(int value)` and `onFuelCollected(double amount)` fire immediately on pickup (ready for profile updates and sound effects); `onRunFinished(RunResult result, RunEndReason reason)` fires once when the run ends by sustained rollover or fuel depletion.
- **Lifecycle**: `pauseRun()`, `resumeRun()`, and `restartRun()` manage the active run. Restarting clears pedal inputs inside `RunSimulation`, disposes and recreates the vehicle and section bodies, resets distance, fuel, and `coinsEarned`, and preserves `coinBalance`.
