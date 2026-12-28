enum TerrainId { dirtHills, ice, swamp }

class TerrainDefinition {
  const TerrainDefinition({
    required this.id,
    required this.surfaceGrip,
    required this.rollingResistance,
  });

  final TerrainId id;
  final double surfaceGrip;
  final double rollingResistance;
}
