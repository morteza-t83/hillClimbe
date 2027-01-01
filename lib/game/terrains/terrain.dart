import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

/// A deterministic track that the scene can load a section at a time.
abstract class Terrain {
  const Terrain();
  Vector2 get spawnPosition;

  /// Find the section at a world x coordinate, clamping before the start to 0.
  int sectionIndexAt(double x);

  /// Height of the drivable surface in world coordinates, including for
  /// unloaded sections. Coordinates before the start use the starting height.
  double surfaceYAt(double x);

  double pickupPlacementYAt(double x) => surfaceYAt(x);

  /// Current surface for pickups, including any moving collision bodies.
  double pickupSurfaceYAt(double x, Body? ground) => surfaceYAt(x);

  void updateSectionPhysics(Body ground, double runTime, double dt) {}

  /// Build collision geometry for a non-negative section index in [world].
  /// Tag the body with its TerrainDefinition for vehicle contact queries.
  /// The scene passes the returned body back when unloading.
  Body createSectionBody(World world, int index);

  /// Draw the same section in world coordinates.
  void renderSection(Canvas canvas, int index);

  void renderLoadedSection(Canvas canvas, int index, Body ground) =>
      renderSection(canvas, index);

  void destroySectionBody(World world, Body body) => world.destroyBody(body);
}
