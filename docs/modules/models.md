# Shared models

`lib/model/` defines the data shared by the app, game, and future profile storage.

- `VehicleDefinition` holds a typed vehicle ID and base stats. `TerrainDefinition` holds a typed terrain ID and surface properties. The [buggy and dirt hills module](buggy-and-dirt-hills.md) supplies the starter configuration and track sections.
- `RunResult` carries a completed attempt’s vehicle, terrain, distance in meters, and coins earned for results and sharing. Live fuel, inputs, and pause state belong to the game.

See [Player data](player-data.md) for the profile and settings.
