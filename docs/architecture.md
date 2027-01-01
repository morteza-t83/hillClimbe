# Game Architecture

The [product specification](spec.md) defines the agreed behavior. The [assignment](assignment.md) is the authoritative source for delivery requirements.

## Modules and Dependencies

Flutter renders the menus, selection screens, shop, settings, and results. Flame manages the scene, camera, and gameplay rendering. Forge2D simulates the motion of the body and wheels, forces, and collisions. The scene integrates with Forge2D through `flame_forge2d`. [Flame and Forge2D integration documentation](https://pub.dev/documentation/flame_forge2d/latest/)

The folders define where responsibilities belong. Each module can organize its own files, classes, and subfolders as it grows.

| Area | Responsibility | Internal dependencies |
| --- | --- | --- |
| `app/` | Start the app, manage navigation, theming, and localization, and connect the game, screens, and player data. | `features/`, `game/`, `player_data/`, `model/` |
| `game/` | Own the driving scene, physics, controls, tracks, and live run state. Accept run configuration and report gameplay events and results. | `model/` |
| `player_data/` | Own the profile, settings, and saved progress. Validate and apply progression changes and handle persistence. | `model/` |
| `features/` | Own the selection, shop, settings, and results interfaces. Display state, request changes, and show outcomes. | `player_data/`, `model/` |
| `model/` | Define the vehicle and terrain data and run results shared across modules. | None |
| `test/` | Verify game behavior, progression and persistence rules, and representative UI flows. | Modules under test |

The app connects gameplay events to profile updates. A coin pickup changes the balance through player data. At the end of a run, player data checks the record and the results feature uses the run result for display and sharing.

## Run State and Tracks

Body and wheel positions, control inputs, pause state, fuel, distance, and end conditions belong to the current run. Restarting creates fresh run state and preserves the player profile.

Dirt Hills uses eight handcrafted track sections and a seed chosen at the start of each run. Each group contains all eight sections, with the two bridges separated by solid ground. The seed keeps the order stable within the run, including when a section is unloaded and revisited. The scene loads sections near the vehicle and releases sections that move out of range, including each bridge’s dynamic planks and joints.

Simulation tests check consistency across typical frame rates. The physics time step and loop implementation will be chosen during implementation and evaluated using those tests.

## Player Profile and Persistence

At startup, the app reads the profile from one `shared_preferences` key and keeps it in memory. The profile includes the coin balance, unlocks, upgrades, paint colors, nitro, records for each vehicle–terrain combination, and settings. The app saves the profile as JSON under the same key. The UI gets updated values from operation results. Profile synchronization does not require `ValueNotifier` or a state management package.

Profile changes run sequentially. A purchase checks the most recent balance, deducts the cost, and records the item as one logical update. The resulting profile is saved in one write. For example, with a balance of 20 coins, a second purchase costing 15 coins must see the balance after the first purchase. Collecting a coin updates the balance immediately, and its write is queued in the same sequence. The game loop does not need to reread persistent storage each frame.

A completed plugin write does not guarantee that the data has already reached disk. Acceptance testing must verify that progress survives a normal close and relaunch. The interface must handle read and write failures as error states. [Official `shared_preferences` documentation](https://pub.dev/packages/shared_preferences)

## Testing and Delivery Strategy

- **Logic and data tests** cover successful purchases, insufficient funds, upgrade caps, repeated requests, shared upgrade levels, immediate coin credit, independent records, and restoring a saved profile.
- **Simulation tests** use fixed controls and tracks to verify the effects of terrain and tire upgrades on movement, differences between vehicles, sustained rollovers, fuel depletion and pickups, nitro effects, and behavior at different frame rates.
- **UI tests** cover a few representative flows, including selection and results, pause and resume, and changes to language and layout direction.
- **Android checks** verify touch controls and the system share sheet on an Android device or emulator before release.
- **CI/CD** runs automated tests when code changes and on each release commit. The APK build job depends on the test job passing for the same commit. The release build is available as a CI artifact and, after a successful build, is attached to the GitHub Release for that tag.

## Open Implementation Decisions

- The Flutter version and compatible versions of Flame, Forge2D, and other dependencies.
- Implementation of the body and wheel models, the physics time step, and the details of loading track sections.
- The choice between a ghost and a replay and, if needed, the format for recording run data.
- The exact JSON schema and recovery behavior for incomplete or corrupted data, consistent with the requirements to preserve progress and show an appropriate error.

See [Open Implementation Decisions](spec.md#open-implementation-decisions) in the product specification for game values and balance.
