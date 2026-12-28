import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hill_climbe/model/terrain.dart';
import 'package:hill_climbe/model/vehicle.dart';
import 'package:hill_climbe/player_data/player_profile.dart';
import 'package:hill_climbe/player_data/player_settings.dart';

final settings = PlayerSettings(
  musicVolume: 0.25,
  soundEffectsVolume: 0.8,
  isMuted: true,
  language: GameLanguage.english,
);

void main() {
  test('initial profile unlocks the agreed starters and has no records', () {
    final profile = PlayerProfile.initial(
      coinBalance: 40,
      nitroQuantity: 2,
      settings: settings,
    );

    expect(profile.coinBalance, 40);
    expect(profile.nitroQuantity, 2);
    expect(profile.unlockedVehicles, {VehicleId.lightweightBuggy});
    expect(profile.unlockedTerrains, {TerrainId.dirtHills});
    expect(profile.upgradeLevel(UpgradeCategory.engine), 0);
    expect(profile.ownedPaints, isEmpty);
    expect(profile.selectedPaints, isEmpty);
    expect(
      profile.distanceRecord(VehicleId.lightweightBuggy, TerrainId.dirtHills),
      isNull,
    );
  });

  test('JSON round-trip preserves all progress and independent records', () {
    const bluePaint = PaintId('blue-sample');
    const redPaint = PaintId('red-sample');
    const buggy = VehicleId.lightweightBuggy;
    const rallyCar = VehicleId.winterRallyCar;
    final profile = PlayerProfile(
      coinBalance: 45,
      unlockedVehicles: const {buggy, rallyCar},
      unlockedTerrains: const {TerrainId.dirtHills, TerrainId.ice},
      upgradeLevels: const {UpgradeCategory.tires: 2},
      ownedPaints: const {bluePaint, redPaint},
      selectedPaints: const {buggy: bluePaint, rallyCar: redPaint},
      nitroQuantity: 3,
      distanceRecords: const {
        buggy: {TerrainId.dirtHills: 210, TerrainId.ice: 105.5},
        rallyCar: {TerrainId.ice: 180.25},
      },
      settings: settings,
    );

    final savedJson = jsonDecode(jsonEncode(profile)) as Map<String, Object?>;
    final restored = PlayerProfile.fromJson(savedJson);

    expect(restored.toJson(), profile.toJson());
    expect(restored.upgradeLevel(UpgradeCategory.tires), 2);
    expect(restored.selectedPaints, {buggy: bluePaint, rallyCar: redPaint});
    expect(restored.distanceRecord(buggy, TerrainId.ice), 105.5);
    expect(restored.distanceRecord(rallyCar, TerrainId.ice), 180.25);
    expect(restored.distanceRecord(buggy, TerrainId.dirtHills), 210);
    expect(restored.distanceRecord(rallyCar, TerrainId.dirtHills), isNull);
    expect(restored.settings.language, GameLanguage.english);
    expect(restored.settings.isMuted, isTrue);
    expect(restored.settings.musicVolume, 0.25);
    expect(restored.settings.soundEffectsVolume, 0.8);
  });

  test('profile snapshots caller collections including nested records', () {
    const buggy = VehicleId.lightweightBuggy;
    const dirtHills = TerrainId.dirtHills;
    final vehicles = {buggy};
    final buggyRecords = {dirtHills: 100.0};
    final records = {buggy: buggyRecords};
    final profile = PlayerProfile(
      coinBalance: 0,
      unlockedVehicles: vehicles,
      unlockedTerrains: const {dirtHills},
      upgradeLevels: const {},
      ownedPaints: const {},
      selectedPaints: const {},
      nitroQuantity: 0,
      distanceRecords: records,
      settings: settings,
    );

    vehicles.clear();
    buggyRecords[dirtHills] = 200;
    records.clear();

    expect(profile.unlockedVehicles, {buggy});
    expect(profile.distanceRecord(buggy, dirtHills), 100);
    expect(() => profile.unlockedVehicles.clear(), throwsUnsupportedError);
    expect(() => profile.distanceRecords.clear(), throwsUnsupportedError);
    expect(
      () => profile.distanceRecords[buggy]!.clear(),
      throwsUnsupportedError,
    );
  });

  test('malformed saves fail instead of silently discarding progress', () {
    final saved = PlayerProfile.initial(
      coinBalance: 40,
      nitroQuantity: 0,
      settings: settings,
    ).toJson();

    expect(
      () => PlayerProfile.fromJson({...saved}..remove('coinBalance')),
      throwsFormatException,
    );
    expect(
      () => PlayerProfile.fromJson({...saved, 'coinBalance': -1}),
      throwsFormatException,
    );
    expect(
      () => PlayerProfile.fromJson({
        ...saved,
        'unlockedVehicles': ['unknown'],
      }),
      throwsFormatException,
    );
    expect(
      () => PlayerProfile.fromJson({
        ...saved,
        'settings': {...settings.toJson(), 'musicVolume': 1.5},
      }),
      throwsFormatException,
    );
  });

  test('settings restore Persian and integer JSON volume endpoints', () {
    final restored = PlayerSettings.fromJson({
      'musicVolume': 0,
      'soundEffectsVolume': 1,
      'isMuted': false,
      'language': 'fa',
    });

    expect(restored.language, GameLanguage.persian);
    expect(restored.musicVolume, 0.0);
    expect(restored.soundEffectsVolume, 1.0);
    expect(restored.isMuted, isFalse);
    expect(restored.toJson()['language'], 'fa');
  });
}
