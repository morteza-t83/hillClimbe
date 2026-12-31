# Game logic and physics

`lib/game/` owns the 2D driving scene, run simulation loop, run lifecycle, pickups, Flame rendering, and driving HUD. It integrates directly with the [`Vehicle`](../../lib/game/vehicles/vehicle.dart) and [`Terrain`](../../lib/game/terrains/terrain.dart) interfaces documented in [Lightweight buggy and dirt hills](buggy-and-dirt-hills.md), and depends only on `lib/model/`.

## Files and responsibilities

- `run_config.dart`: Defines `RunConfig`, accepting a `VehicleFactory`, `Terrain`, typed IDs, initial coin balance, fuel and rollover parameters, and gameplay event callbacks (`onCoinCollected`, `onFuelCollected`, `onRunFinished`). Provides `RunConfig.starter()` for `LightweightBuggy` on `DirtHills`.
- `run_state.dart`: Defines immutable run state types (`RunStatus`, `RunEndReason`, `ControlInput`, `RunSnapshot`, `PickupItem`).
- `run_simulation.dart`: Headless Forge2D simulation (`RunSimulation`) using a 60 Hz vsync-snapped fixed timestep accumulator (`1/60` s, clamped frame delta) for consistent behavior across typical frame rates. Loads and unloads `Terrain` section bodies around the vehicle, drives `Vehicle.setDriveInput` once per physics step, places deterministic coin and fuel pickups via `Terrain.surfaceYAt`, and enforces idle + throttle fuel depletion and sustained rollover detection.
- `driving_scene.dart`: Flame `FlameGame` (`DrivingScene`) that steps `RunSimulation`, locks the camera directly to the vehicle position, draws a cached parallax sky and distant hill backdrop matching the `DirtHills` palette, delegates terrain and vehicle drawing in world meters (`Terrain.renderSection` and `Vehicle.render`), renders pickups, and publishes throttled `RunSnapshot` updates.
- `driving_screen.dart`: Standalone Flutter widget (`DrivingScreen`) aligned with the UI mockup palette, featuring semi-transparent 3D-tilting gas/brake pedals, keyboard controls (`A`/`D` or Left/Right arrows, `P`/`Esc` for pause, `R` for restart), fuel/coin/distance HUD, speedometer dial, pause overlay, and run-result overlay.

## Integration contract

- **Input**: Pass a `RunConfig` containing the selected `VehicleFactory`, `Terrain`, `VehicleId`, `TerrainId`, current spendable `initialCoinBalance`, and callbacks.
- **Events**: `onCoinCollected(int value)` and `onFuelCollected(double amount)` fire immediately on pickup (ready for profile updates and sound effects); `onRunFinished(RunResult result, RunEndReason reason)` fires once when the run ends by sustained rollover or fuel depletion.
- **Lifecycle**: `pauseRun()`, `resumeRun()`, and `restartRun()` manage the active run. Restarting disposes and recreates the vehicle and section bodies, resets distance, fuel, and `coinsEarned`, and preserves `coinBalance`.
