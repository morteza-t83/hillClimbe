import '../model/terrain.dart';
import '../model/vehicle.dart';
import 'player_settings.dart';

enum UpgradeCategory { engine, tires, suspension }

extension type const PaintId(String value) {}

class PlayerProfile {
  PlayerProfile({
    required int coinBalance,
    required Set<VehicleId> unlockedVehicles,
    required Set<TerrainId> unlockedTerrains,
    required Map<UpgradeCategory, int> upgradeLevels,
    required Set<PaintId> ownedPaints,
    required Map<VehicleId, PaintId> selectedPaints,
    required int nitroQuantity,
    required Map<VehicleId, Map<TerrainId, double>> distanceRecords,
    required this.settings,
  }) : coinBalance = RangeError.checkNotNegative(coinBalance, 'coinBalance'),
       unlockedVehicles = Set.unmodifiable(unlockedVehicles),
       unlockedTerrains = Set.unmodifiable(unlockedTerrains),
       upgradeLevels = Map.unmodifiable(upgradeLevels),
       ownedPaints = Set.unmodifiable(ownedPaints),
       selectedPaints = Map.unmodifiable(selectedPaints),
       nitroQuantity = RangeError.checkNotNegative(
         nitroQuantity,
         'nitroQuantity',
       ),
       distanceRecords = Map.unmodifiable({
         for (final entry in distanceRecords.entries)
           entry.key: Map<TerrainId, double>.unmodifiable(entry.value),
       });

  factory PlayerProfile.initial({
    required int coinBalance,
    required int nitroQuantity,
    required PlayerSettings settings,
  }) => PlayerProfile(
    coinBalance: coinBalance,
    unlockedVehicles: const {VehicleId.lightweightBuggy},
    unlockedTerrains: const {TerrainId.dirtHills},
    upgradeLevels: const {},
    ownedPaints: const {},
    selectedPaints: const {},
    nitroQuantity: nitroQuantity,
    distanceRecords: const {},
    settings: settings,
  );

  factory PlayerProfile.fromJson(Map<String, Object?> json) {
    try {
      final upgradeLevels = json['upgradeLevels'] as Map<String, Object?>;
      final selectedPaints = json['selectedPaints'] as Map<String, Object?>;
      final distanceRecords = json['distanceRecords'] as Map<String, Object?>;

      return PlayerProfile(
        coinBalance: json['coinBalance'] as int,
        unlockedVehicles: {
          for (final id in json['unlockedVehicles'] as List<Object?>)
            VehicleId.values.byName(id as String),
        },
        unlockedTerrains: {
          for (final id in json['unlockedTerrains'] as List<Object?>)
            TerrainId.values.byName(id as String),
        },
        upgradeLevels: {
          for (final entry in upgradeLevels.entries)
            UpgradeCategory.values.byName(entry.key): entry.value as int,
        },
        ownedPaints: {
          for (final id in json['ownedPaints'] as List<Object?>)
            PaintId(id as String),
        },
        selectedPaints: {
          for (final entry in selectedPaints.entries)
            VehicleId.values.byName(entry.key): PaintId(entry.value as String),
        },
        nitroQuantity: json['nitroQuantity'] as int,
        distanceRecords: {
          for (final entry in distanceRecords.entries)
            VehicleId.values.byName(entry.key): {
              for (final record
                  in (entry.value as Map<String, Object?>).entries)
                TerrainId.values.byName(record.key): (record.value as num)
                    .toDouble(),
            },
        },
        settings: PlayerSettings.fromJson(
          json['settings'] as Map<String, Object?>,
        ),
      );
    } on TypeError {
      throw const FormatException('Missing or invalid player profile fields');
    } on ArgumentError catch (error) {
      throw FormatException('Invalid player profile value: ${error.message}');
    }
  }

  final int coinBalance;
  final Set<VehicleId> unlockedVehicles;
  final Set<TerrainId> unlockedTerrains;
  final Map<UpgradeCategory, int> upgradeLevels;
  final Set<PaintId> ownedPaints;
  final Map<VehicleId, PaintId> selectedPaints;
  final int nitroQuantity;
  final Map<VehicleId, Map<TerrainId, double>> distanceRecords;
  final PlayerSettings settings;

  int upgradeLevel(UpgradeCategory category) => upgradeLevels[category] ?? 0;

  double? distanceRecord(VehicleId vehicle, TerrainId terrain) =>
      distanceRecords[vehicle]?[terrain];

  Map<String, Object?> toJson() => {
    'coinBalance': coinBalance,
    'unlockedVehicles': [for (final id in unlockedVehicles) id.name],
    'unlockedTerrains': [for (final id in unlockedTerrains) id.name],
    'upgradeLevels': {
      for (final entry in upgradeLevels.entries) entry.key.name: entry.value,
    },
    'ownedPaints': [for (final id in ownedPaints) id.value],
    'selectedPaints': {
      for (final entry in selectedPaints.entries)
        entry.key.name: entry.value.value,
    },
    'nitroQuantity': nitroQuantity,
    'distanceRecords': {
      for (final entry in distanceRecords.entries)
        entry.key.name: {
          for (final record in entry.value.entries)
            record.key.name: record.value,
        },
    },
    'settings': settings.toJson(),
  };
}
