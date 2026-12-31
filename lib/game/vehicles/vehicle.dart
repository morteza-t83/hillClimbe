import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

/// A vehicle spawned in the scene's physics world for one run.
abstract interface class Vehicle {
  /// Snapshot of chassis position in world meters. Positive y points down.
  Vector2 get position;

  /// Snapshot of chassis velocity in world meters per second.
  Vector2 get linearVelocity;

  /// Chassis angle in radians.
  double get angle;

  /// Read after the physics step, before unloading track bodies.
  int get groundedWheelCount;

  /// Read after the physics step, before unloading track bodies.
  bool get chassisTouchesTrack;

  /// Apply current inputs in [0, 1] once before each physics step, using the
  /// previous step's contacts. On the ground, brake takes priority and
  /// reverses after slowing forward motion. In the air, accelerator pitches
  /// the nose up and brake pitches it down. Zero for both lets the vehicle coast.
  void setDriveInput({required double accelerator, required double brake});

  /// Remove all vehicle bodies and joints from the world it was spawned in.
  /// Call once outside a physics step when disposing of the vehicle.
  void removeFrom(World world);

  /// Draw the vehicle in world coordinates.
  void render(Canvas canvas);
}
