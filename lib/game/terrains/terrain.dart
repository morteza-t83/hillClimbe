import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

/// A deterministic track that the scene can load a section at a time.
abstract interface class Terrain {
  Vector2 get spawnPosition;

  /// Find the section at a world x coordinate, clamping before the start to 0.
  int sectionIndexAt(double x);

  /// Height of the drivable surface in world coordinates, including for
  /// unloaded sections. Coordinates before the start use the starting height.
  double surfaceYAt(double x);

  /// Build collision geometry for a non-negative section index in [world].
  /// Tag the body with its TerrainDefinition for vehicle contact queries.
  /// The scene owns the returned body and destroys it when unloading.
  Body createSectionBody(World world, int index);

  /// Draw the same section in world coordinates.
  void renderSection(Canvas canvas, int index);
}
