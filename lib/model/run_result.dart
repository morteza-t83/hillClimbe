import 'terrain.dart';
import 'vehicle.dart';

class RunResult {
  const RunResult({
    required this.vehicle,
    required this.terrain,
    required this.distanceMeters,
    required this.coinsEarned,
  });

  final VehicleId vehicle;
  final TerrainId terrain;
  final double distanceMeters;
  final int coinsEarned;
}
