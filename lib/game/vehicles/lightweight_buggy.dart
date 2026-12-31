import 'dart:math' as math;
import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

import '../../model/terrain.dart';
import '../../model/vehicle.dart';
import 'vehicle.dart';

class LightweightBuggy implements Vehicle {
  LightweightBuggy._(this.chassis, this.wheels, this._suspension);

  static const definition = VehicleDefinition(
    id: VehicleId.lightweightBuggy,
    topSpeed: 15,
    acceleration: 8,
    grip: 0.64,
    mass: 4.4,
    wheelRadius: 0.43,
    centerOfGravityHeight: 0.8,
  );

  static const _halfLength = 1.08;
  static const _halfHeight = 0.24;
  static const _halfWheelbase = 0.85;
  static const _chassisMassFraction = 0.8;
  static const _groundAngularDamping = 1.5;
  static const _airAngularDamping = 0.8;
  static const _airPitchTorque = 5.0;
  static const _reverseTopSpeed = 4.0;
  static const _reverseEngagementSpeed = 0.25;
  static const _cageCorners = [
    Offset(-0.82, -0.2),
    Offset(-0.48, -0.76),
    Offset(0.15, -0.76),
    Offset(0.55, -0.2),
  ];

  final Body chassis;
  final List<Body> wheels;
  final List<WheelJoint> _suspension;

  static LightweightBuggy spawn(World world, Vector2 position) {
    final chassis =
        world.createBody(
          BodyDef(
            type: BodyType.dynamic,
            position: position,
            angularDamping: _groundAngularDamping,
          ),
        )..createFixture(
          FixtureDef(
            PolygonShape()..setAsBoxXY(_halfLength, _halfHeight),
            density:
                definition.mass *
                _chassisMassFraction /
                (4 * _halfLength * _halfHeight),
            friction: 0.35,
          ),
        );
    chassis.createFixture(
      FixtureDef(
        PolygonShape()..set([
          for (final corner in _cageCorners) Vector2(corner.dx, corner.dy),
        ]),
        density: 0,
        friction: 0.35,
      ),
    );

    final radius = definition.wheelRadius;
    final wheelDensity =
        definition.mass *
        (1 - _chassisMassFraction) /
        (2 * math.pi * radius * radius);
    final wheels = <Body>[];
    final suspension = <WheelJoint>[];
    for (final x in [-_halfWheelbase, _halfWheelbase]) {
      final hub =
          position + Vector2(x, definition.centerOfGravityHeight - radius);
      final wheel =
          world.createBody(BodyDef(type: BodyType.dynamic, position: hub))
            ..createFixture(
              FixtureDef(
                CircleShape(radius: radius),
                density: wheelDensity,
                friction: definition.grip,
              ),
            );
      final joint = WheelJoint(
        WheelJointDef<Body, Body>()
          ..initialize(chassis, wheel, hub, Vector2(0, 1))
          ..frequencyHz = 5
          ..dampingRatio = 0.8,
      );
      world.createJoint(joint);
      wheels.add(wheel);
      suspension.add(joint);
    }
    return LightweightBuggy._(chassis, List.unmodifiable(wheels), suspension);
  }

  @override
  Vector2 get position => chassis.position.clone();

  @override
  Vector2 get linearVelocity => chassis.linearVelocity.clone();

  @override
  double get angle => chassis.angle;

  @override
  int get groundedWheelCount => wheels.where(_touchesTrack).length;

  @override
  bool get chassisTouchesTrack => _touchesTrack(chassis);

  static bool _touchesTrack(Body body) => body.contacts.any((contact) {
    final other = contact.fixtureA.body == body
        ? contact.fixtureB
        : contact.fixtureA;
    return contact.isTouching() &&
        !other.isSensor &&
        other.body.userData is TerrainDefinition;
  });

  @override
  void setDriveInput({required double accelerator, required double brake}) {
    final throttle = accelerator.clamp(0.0, 1.0);
    final braking = brake.clamp(0.0, 1.0);
    final airborne = groundedWheelCount == 0 && !chassisTouchesTrack;
    chassis.angularDamping = airborne
        ? _airAngularDamping
        : _groundAngularDamping;

    if (airborne) {
      final pitch = braking - throttle;
      if (pitch != 0) {
        chassis.applyTorque(pitch * _airPitchTorque);
      }
      _setWheelMotors(speed: 0, torque: 0);
      return;
    }

    final driveTorque =
        definition.mass * definition.acceleration * definition.wheelRadius / 2;
    final torque = driveTorque * (braking > 0 ? braking * 1.8 : throttle);
    double targetSpeed = 0;
    if (braking > 0) {
      if (chassis.linearVelocity.x <= _reverseEngagementSpeed) {
        targetSpeed = -_reverseTopSpeed;
      }
    } else if (throttle > 0) {
      targetSpeed = definition.topSpeed;
    }
    _setWheelMotors(
      speed: targetSpeed / definition.wheelRadius,
      torque: torque,
    );
  }

  void _setWheelMotors({required double speed, required double torque}) {
    for (final joint in _suspension) {
      if (joint.motorSpeed == speed && joint.getMaxMotorTorque() == torque) {
        continue;
      }
      joint
        ..motorSpeed = speed
        ..setMaxMotorTorque(torque)
        ..enableMotor(torque > 0);
    }
  }

  @override
  void removeFrom(World world) {
    for (final wheel in wheels) {
      world.destroyBody(wheel);
    }
    world.destroyBody(chassis);
  }

  @override
  void render(Canvas canvas, {Color paintColor = const Color(0xffffa539)}) {
    final tirePaint = Paint()..color = const Color(0xff24272c);
    final rimPaint = Paint()..color = const Color(0xffaeb9c0);
    final tubePaint = Paint()
      ..color = const Color(0xff303940)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.1;
    final radius = definition.wheelRadius;

    canvas.save();
    canvas.translate(chassis.position.x, chassis.position.y);
    canvas.rotate(chassis.angle);
    final cage = Path()..addPolygon(_cageCorners, true);
    canvas.drawPath(cage, tubePaint);
    final bodywork = Path()
      ..moveTo(-_halfLength, 0.11)
      ..lineTo(-_halfLength, -0.19)
      ..lineTo(-0.65, -0.24)
      ..lineTo(0.61, -0.17)
      ..lineTo(_halfLength, -0.09)
      ..lineTo(0.95, 0.19)
      ..lineTo(-0.8, 0.23)
      ..close();
    canvas.drawPath(bodywork, Paint()..color = paintColor);
    canvas.drawPath(bodywork, tubePaint);
    canvas.restore();

    for (final wheel in wheels) {
      canvas.save();
      canvas.translate(wheel.position.x, wheel.position.y);
      canvas.rotate(wheel.angle);
      canvas.drawCircle(Offset.zero, radius, tirePaint);
      canvas.drawCircle(Offset.zero, radius * 0.56, rimPaint);
      canvas.drawLine(
        Offset(-radius * 0.42, 0),
        Offset(radius * 0.42, 0),
        tubePaint,
      );
      canvas.drawLine(
        Offset(0, -radius * 0.42),
        Offset(0, radius * 0.42),
        tubePaint,
      );
      canvas.restore();
    }
  }
}
