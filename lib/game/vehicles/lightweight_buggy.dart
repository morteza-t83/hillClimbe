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
  static const _airAngularDamping = 0.9;
  static const _airPitchSpeed = 3.2;
  static const _airPitchResponse = 7.5;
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
  bool _hasTouchedGround = false;
  bool _airControlActive = false;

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
      // Ignore the short spawn drop and minor bumps while travelling forward.
      final hasFlight = _hasTouchedGround
          ? chassis.linearVelocity.y < -1.8 || _airControlActive
          : chassis.linearVelocity.y > 3.5;
      _airControlActive = hasFlight;
      if (pitch != 0 && hasFlight) {
        final targetSpeed = pitch * _airPitchSpeed;
        chassis.applyTorque(
          chassis.inertia *
              (targetSpeed - chassis.angularVelocity) *
              _airPitchResponse,
        );
      }
      _setWheelMotors(speed: 0, torque: 0);
      return;
    }

    _hasTouchedGround = true;
    _airControlActive = false;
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
    final tirePaint = Paint()..color = const Color(0xff1b2a33);
    final rimPaint = Paint()..color = const Color(0xffd9dfdc);
    final tubePaint = Paint()
      ..color = const Color(0xff1b2a33)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.065;
    final lamp = Paint()..color = const Color(0xffffc62e);
    final shell = Paint()..color = paintColor;
    final radius = definition.wheelRadius;

    canvas.save();
    canvas.translate(chassis.position.x, chassis.position.y);
    canvas.rotate(chassis.angle);
    canvas.drawRRect(
      RRect.fromLTRBR(-0.32, -0.5, -0.02, -0.12, const Radius.circular(0.11)),
      Paint()..color = const Color(0xff0c727c),
    );
    const helmet = Offset(-0.16, -0.49);
    canvas.drawCircle(helmet, 0.153, lamp);
    canvas.drawCircle(helmet, 0.153, tubePaint);
    canvas.drawRRect(
      RRect.fromLTRBR(
        -0.15,
        -0.54,
        -0.015,
        -0.44,
        const Radius.circular(0.025),
      ),
      tirePaint,
    );
    final cage = Path()..addPolygon(_cageCorners, false);
    canvas.drawPath(cage, tubePaint);
    canvas.drawLine(_cageCorners[1], const Offset(-0.32, -0.21), tubePaint);
    canvas.drawLine(
      const Offset(-0.38, -0.83),
      const Offset(0.06, -0.83),
      tubePaint,
    );
    for (final x in [-0.29, -0.03]) {
      canvas.drawCircle(Offset(x, -0.83), 0.047, lamp);
    }
    final spoiler = Path()
      ..addPolygon(const [
        Offset(-1.01, -0.22),
        Offset(-1.13, -0.5),
        Offset(-0.81, -0.43),
        Offset(-0.7, -0.21),
      ], true);
    canvas.drawPath(spoiler, shell);
    canvas.drawPath(spoiler, tubePaint);
    const steeringWheel = Offset(0.19, -0.31);
    canvas.drawLine(const Offset(0.28, -0.15), steeringWheel, tubePaint);
    canvas.save();
    canvas.translate(steeringWheel.dx, steeringWheel.dy);
    canvas.rotate(0.4);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 0.10, height: 0.19),
      tubePaint,
    );
    canvas.restore();
    const hand = Offset(0.15, -0.36);
    canvas.drawPath(
      Path()
        ..moveTo(-0.20, -0.33)
        ..quadraticBezierTo(-0.06, -0.26, hand.dx, hand.dy),
      Paint()
        ..color = const Color(0xff0c727c)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.075,
    );
    canvas.drawCircle(hand, 0.045, Paint()..color = const Color(0xfff5bc84));
    final bodywork = Path()
      ..moveTo(-_halfLength, 0.11)
      ..lineTo(-_halfLength, -0.14)
      ..quadraticBezierTo(-1.08, -0.24, -0.97, -0.24)
      ..lineTo(-0.61, -0.26)
      ..lineTo(-0.43, -0.16)
      ..lineTo(0.23, -0.16)
      ..lineTo(0.49, -0.27)
      ..quadraticBezierTo(0.9, -0.24, 1.03, -0.11)
      ..quadraticBezierTo(1.13, -0.03, 1.05, 0.13)
      ..lineTo(0.96, 0.23)
      ..lineTo(-0.79, 0.23)
      ..close();
    canvas.drawPath(bodywork, shell);
    canvas.drawPath(bodywork, tubePaint);
    canvas.drawLine(
      const Offset(-0.34, -0.015),
      const Offset(0.32, -0.015),
      Paint()
        ..color = const Color(0xfffff4da)
        ..strokeWidth = 0.073
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(-0.4, 0.22),
      const Offset(0.42, 0.22),
      tubePaint,
    );
    canvas.drawCircle(const Offset(1, -0.095), 0.07, lamp);
    canvas.drawCircle(const Offset(1, -0.095), 0.07, tubePaint);
    canvas.restore();

    for (final wheel in wheels) {
      canvas.save();
      canvas.translate(wheel.position.x, wheel.position.y);
      canvas.rotate(wheel.angle);
      canvas.drawCircle(Offset.zero, radius, tirePaint);
      final tread = Paint()
        ..color = const Color(0xff3d4e58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.043;
      for (var i = 0; i < 18; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: radius * 0.87),
          i * math.pi / 9,
          0.17,
          false,
          tread,
        );
      }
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
