# Player data

`lib/player_data/` defines the player profile and settings. It uses vehicle and terrain IDs from [shared models](models.md) for ownership and distance records.

- `PlayerProfile` snapshots coin balance, unlocks, shared upgrade levels, owned paints, per-vehicle paint selections, nitro quantity, distance records, and settings. Records are keyed by both vehicle and terrain. A missing record returns `null`.
- `PlayerSettings` holds independent normalized music and sound effect volumes, a mute switch, and a typed language preference. Muting preserves the volume values for later use.

Use `PlayerProfile.initial` with the configured starting balance, nitro quantity, and settings. It unlocks the lightweight buggy and dirt hills. Upgrade levels count purchased levels, with zero returned for an unpurchased category. Paint IDs identify entries in the future paint catalog.

Use `jsonEncode(profile)` and pass the decoded JSON object to `PlayerProfile.fromJson`. The codec stores enum names for vehicles, terrains, and upgrade categories and language codes `fa` and `en` for settings. Read failures such as missing required fields or unknown IDs surface as `FormatException`. The storage adapter, schema evolution, and recovery policy remain open.
