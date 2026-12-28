enum VehicleId { lightweightBuggy, winterRallyCar, bigWheelOffRoader }

class VehicleDefinition {
  const VehicleDefinition({
    required this.id,
    required this.topSpeed,
    required this.acceleration,
    required this.grip,
    required this.mass,
    required this.wheelRadius,
    required this.centerOfGravityHeight,
  });

  final VehicleId id;
  final double topSpeed;
  final double acceleration;
  final double grip;
  final double mass;
  final double wheelRadius;
  final double centerOfGravityHeight;
}
