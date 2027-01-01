import 'dart:math' as math;
import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

import '../../model/terrain.dart';
import 'terrain.dart';

class DirtHills extends Terrain {
  const DirtHills({this.seed});

  final int? seed;

  static const definition = TerrainDefinition(
    id: TerrainId.dirtHills,
    surfaceGrip: 1,
    rollingResistance: 0,
  );
  static const sectionLength = 36.0;
  static const sectionCount = 8;
  static const _plankHalfThickness = 0.15;

  // Heights use screen coordinates. The first and last spans are flat so
  // every profile can meet every other profile with a shared tangent.
  static const _profiles = <List<Offset>>[
    [
      Offset(4.5, 0),
      Offset(8, -0.9),
      Offset(12.5, 0.55),
      Offset(17, -0.9),
      Offset(21.5, 0.55),
      Offset(26, -0.9),
      Offset(30, 0.55),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(7, -1.1),
      Offset(11, -0.8),
      Offset(15, 2.5),
      Offset(18, 3),
      Offset(21, 3),
      Offset(25, 2.5),
      Offset(29, -0.8),
      Offset(32, -1),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(5, 0),
      Offset(11, -1.6),
      Offset(17, -4.6),
      Offset(20, -6.4),
      Offset(20.8, -6.6),
      Offset(25, -1),
      Offset(29, 1.7),
      Offset(32, 1.3),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(7, -0.6),
      Offset(11, -2.6),
      Offset(21, -2.6),
      Offset(22, -2.5),
      Offset(24, 1.1),
      Offset(28, 1.1),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(6, 0),
      Offset(8, -1),
      Offset(12, -1),
      Offset(14, -2),
      Offset(18, -2),
      Offset(20, -3),
      Offset(24, -3),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(7, -2.4),
      Offset(11, -2.3),
      Offset(16, -0.6),
      Offset(19, -0.9),
      Offset(24, 0.9),
      Offset(27, 0.4),
      Offset(31, 0.9),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(9, -0.7),
      Offset(13, -0.7),
      Offset(23, -0.7),
      Offset(28, -0.7),
      Offset(34, 0),
    ],
    [
      Offset(2, 0),
      Offset(6, -1.1),
      Offset(8, -1.2),
      Offset(28, -1.2),
      Offset(30, -1.1),
      Offset(34, 0),
    ],
  ];

  static final _sections = [
    for (var index = 0; index < sectionCount; index++)
      _SectionShape(_profiles[index], bridge: index >= 6, long: index == 7),
  ];
  static final _bridgeBodies = Expando<List<Body>>();

  @override
  Vector2 get spawnPosition => Vector2(3, -1.2);

  @override
  int sectionIndexAt(double x) => x <= 0 ? 0 : (x / sectionLength).floor();

  int pieceIndexAt(int index) {
    RangeError.checkNotNegative(index, 'index');
    final runSeed = seed;
    if (runSeed == null) return index % sectionCount;
    final group = index ~/ sectionCount;
    final random = math.Random(runSeed ^ (group * 104729));
    final remaining = List<int>.generate(sectionCount, (piece) => piece)
      ..shuffle(random);
    // Alternate the parity on group boundaries to rule out immediate repeats.
    final first = remaining.firstWhere(
      (piece) => piece < 6 && piece.isEven == group.isEven,
    );
    remaining.remove(first);
    final last = remaining.firstWhere(
      (piece) => piece < 6 && piece.isEven == group.isEven,
    );
    remaining.remove(last);
    while ((remaining.indexOf(6) - remaining.indexOf(7)).abs() == 1) {
      remaining.shuffle(random);
    }
    return [first, ...remaining, last][index % sectionCount];
  }

  DirtHillsSection section(int index) =>
      DirtHillsSection._(index * sectionLength, _sections[pieceIndexAt(index)]);

  @override
  double surfaceYAt(double x) {
    final sectionAtX = section(sectionIndexAt(x));
    return sectionAtX._shape.heightAt(math.max(0, x - sectionAtX.startX));
  }

  @override
  double pickupPlacementYAt(double x) {
    final atX = section(sectionIndexAt(x));
    final localX = math.max(0.0, x - atX.startX);
    if (atX._shape.gap case (final left, final right)
        when localX > left.dx && localX < right.dx) {
      final t = (localX - left.dx) / (right.dx - left.dx);
      return left.dy + _bridgeSag(atX._shape.long, t) - _plankHalfThickness;
    }
    return atX._shape.heightAt(localX);
  }

  static double _bridgeSag(bool long, double t) =>
      (long ? 1.2 : 0.43) * math.sin(math.pi * t);

  @override
  double pickupSurfaceYAt(double x, Body? ground) {
    if (ground == null) return surfaceYAt(x);
    final planks = _bridgeBodies[ground];
    if (planks == null) return surfaceYAt(x);
    final sectionAtX = section(sectionIndexAt(x));
    final (left, right) = sectionAtX._shape.gap!;
    final localX = x - sectionAtX.startX;
    if (localX <= left.dx || localX >= right.dx) return surfaceYAt(x);

    double? deckY;
    for (final plank in planks) {
      final shape = plank.fixtures.single.shape as PolygonShape;
      final halfWidth = shape.vertices.first.x.abs();
      final a = plank.worldPoint(Vector2(-halfWidth, -_plankHalfThickness));
      final b = plank.worldPoint(Vector2(halfWidth, -_plankHalfThickness));
      final span = b.x - a.x;
      if (span.abs() < 1e-6 ||
          x < math.min(a.x, b.x) ||
          x > math.max(a.x, b.x)) {
        continue;
      }
      final y = a.y + (b.y - a.y) * (x - a.x) / span;
      deckY = deckY == null ? y : math.min(deckY, y);
    }
    return deckY ?? surfaceYAt(x);
  }

  @override
  Body createSectionBody(World world, int index) {
    final sectionAtIndex = section(index);
    final ground = sectionAtIndex._createGround(world);
    if (sectionAtIndex._shape.gap case final gap?) {
      _bridgeBodies[ground] = _createBridge(
        world,
        ground,
        gap,
        sectionAtIndex._shape.long,
      );
    }
    return ground;
  }

  @override
  void updateSectionPhysics(Body ground, double runTime, double dt) {
    final planks = _bridgeBodies[ground];
    if (planks == null) return;
    for (var i = 0; i < planks.length; i++) {
      final plank = planks[i];
      final span = math.sin(math.pi * (i + 0.5) / planks.length);
      final sway = 4.3 * span * math.sin(4.8 * runTime - 0.5 * i);
      var loadImpulse = 0.0;
      for (final contact in plank.contacts) {
        final other = contact.fixtureA.body == plank
            ? contact.fixtureB
            : contact.fixtureA;
        if (other.body.bodyType != BodyType.dynamic ||
            other.body.userData is TerrainDefinition ||
            other.isSensor ||
            !contact.isTouching()) {
          continue;
        }
        final manifold = contact.manifold;
        for (var point = 0; point < manifold.pointCount; point++) {
          loadImpulse += manifold.points[point].normalImpulse;
        }
      }
      // A given load flexes the deck more in the middle. Limit the added
      // force so a hard landing does not produce a second large impulse.
      final flex = (loadImpulse / dt * (0.15 + 1.6 * span * span)).clamp(
        0.0,
        plank.mass * 18,
      );
      plank.applyForce(Vector2(0, plank.mass * sway + flex));
    }
  }

  @override
  void destroySectionBody(World world, Body body) {
    for (final plank in _bridgeBodies[body] ?? const <Body>[]) {
      world.destroyBody(plank);
    }
    _bridgeBodies[body] = null;
    super.destroySectionBody(world, body);
  }

  @override
  void renderSection(Canvas canvas, int index) => section(index).render(canvas);

  @override
  void renderLoadedSection(Canvas canvas, int index, Body ground) {
    final planks = _bridgeBodies[ground];
    section(index).render(canvas, drawRestingBridge: planks == null);
    if (planks == null) return;
    for (final plank in planks) {
      canvas.save();
      canvas.translate(plank.position.x, plank.position.y);
      canvas.rotate(plank.angle);
      final shape = plank.fixtures.single.shape as PolygonShape;
      _drawPlank(canvas, shape.vertices.first.x.abs());
      canvas.restore();
    }
  }

  static List<Body> _createBridge(
    World world,
    Body ground,
    (Offset, Offset) gap,
    bool long,
  ) {
    final (left, right) = gap;
    final count = long ? 12 : 8;
    final planks = <Body>[];
    final origin = ground.position.x;
    Body previous = ground;
    Vector2 anchor(int i) {
      final t = i / count;
      return Vector2(
        origin + left.dx + (right.dx - left.dx) * t,
        left.dy + _bridgeSag(long, t),
      );
    }

    void hinge(Body a, Body b, Vector2 position) {
      world.createJoint(
        RevoluteJoint(
          RevoluteJointDef<Body, Body>()
            ..initialize(a, b, position)
            ..enableLimit = true
            ..lowerAngle = -0.27
            ..upperAngle = 0.27,
        ),
      );
    }

    for (var i = 0; i < count; i++) {
      final a = anchor(i);
      final b = anchor(i + 1);
      final delta = b - a;
      final plank =
          world.createBody(
            BodyDef(
              type: BodyType.dynamic,
              position: (a + b) * 0.5,
              angle: math.atan2(delta.y, delta.x),
              linearDamping: 1.1,
              angularDamping: 2,
              userData: definition,
            ),
          )..createFixture(
            FixtureDef(
              PolygonShape()
                ..setAsBoxXY(delta.length / 2 + 0.04, _plankHalfThickness),
              density: long ? 4.3 : 5,
              friction: 0.9,
              filter: Filter()..groupIndex = -1,
            ),
          );
      hinge(previous, plank, a);
      planks.add(plank);
      previous = plank;
    }
    hinge(previous, ground, anchor(count));
    return planks;
  }

  static void _drawPlank(Canvas canvas, double halfWidth) {
    canvas.drawRect(
      Rect.fromLTRB(
        -halfWidth,
        -_plankHalfThickness,
        halfWidth,
        _plankHalfThickness,
      ),
      Paint()..color = const Color(0xff794c2b),
    );
    canvas.drawLine(
      Offset(-halfWidth + 0.04, -0.07),
      Offset(halfWidth - 0.04, -0.07),
      Paint()
        ..color = const Color(0xffd09a5c)
        ..strokeWidth = 0.055,
    );
  }
}

class _SectionShape {
  _SectionShape(List<Offset> points, {required bool bridge, required this.long})
    : gap = bridge ? (points[2], points[3]) : null,
      banks = bridge
          ? [
              _sample([Offset.zero, ...points.take(3)]),
              _sample([...points.skip(3), const Offset(36, 0)]),
            ]
          : [
              _sample([Offset.zero, ...points, const Offset(36, 0)]),
            ] {
    paths = [for (final bank in banks) _pathsFor(bank)];
  }

  final bool long;
  final (Offset, Offset)? gap;
  final List<List<Offset>> banks;
  late final List<({Path surface, Path soil})> paths;

  // Hermite interpolation keeps the crests smooth in both rendering and physics.
  static List<Offset> _sample(List<Offset> points) {
    double slope(int i) {
      if (i == 0 || i == points.length - 1) return 0;
      final a = points[i] - points[i - 1];
      final b = points[i + 1] - points[i];
      if (a.dy * b.dy <= 0) return 0;
      return 2 / (a.dx / a.dy + b.dx / b.dy);
    }

    final result = [points.first];
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i], b = points[i + 1], span = b.dx - a.dx;
      final steps = (span / 0.55).ceil();
      final ma = slope(i) * span, mb = slope(i + 1) * span;
      for (var j = 1; j <= steps; j++) {
        final t = j / steps, t2 = t * t, t3 = t2 * t;
        result.add(
          Offset(
            a.dx + span * t,
            (2 * t3 - 3 * t2 + 1) * a.dy +
                (t3 - 2 * t2 + t) * ma +
                (-2 * t3 + 3 * t2) * b.dy +
                (t3 - t2) * mb,
          ),
        );
      }
    }
    return result;
  }

  double heightAt(double x) {
    for (final bank in banks) {
      if (x < bank.first.dx || x > bank.last.dx) continue;
      for (var i = 1; i < bank.length; i++) {
        final a = bank[i - 1], b = bank[i];
        if (x <= b.dx) return a.dy + (b.dy - a.dy) * (x - a.dx) / (b.dx - a.dx);
      }
    }
    // This static query uses the anchor height when there is no solid ground.
    return gap?.$1.dy ?? 0;
  }

  static ({Path surface, Path soil}) _pathsFor(List<Offset> bank) {
    final surface = Path()..addPolygon(bank, false);
    final soil = Path.from(surface)
      ..lineTo(bank.last.dx, 40)
      ..lineTo(bank.first.dx, 40)
      ..close();
    return (surface: surface, soil: soil);
  }
}

class DirtHillsSection {
  const DirtHillsSection._(this.startX, this._shape);
  final double startX;
  final _SectionShape _shape;
  List<Offset> get profile => _shape.banks.expand((bank) => bank).toList();

  static const _startingBarrier = Rect.fromLTRB(0, -5, 0.2, 0.15);
  static final _barrierPaint = Paint()..color = const Color(0xff6b4226);
  static final _soilPaint = Paint()..color = const Color(0xff8a5531);
  static final _grass = Paint()
    ..color = const Color(0xff5d9e34)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.23;
  static final _shine = Paint()
    ..color = const Color(0xff8cc84b)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.055;
  static final _layers = [
    for (final color in [0xffbd7f4e, 0xffa56a3e])
      Paint()
        ..color = Color(color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.68,
  ];
  static final _pebble = Paint()..color = const Color(0xff7a4727);
  static final _trunk = Path()
    ..addPolygon(const [
      Offset(-5, 4),
      Offset(-3, -42),
      Offset(3, -42),
      Offset(5, 4),
    ], true);
  static final _darkLeaves = Paint()..color = const Color(0xff4d8f3a);
  static final _leaves = Paint()..color = const Color(0xff61a848);
  static final _leafHighlight = Paint()..color = const Color(0xff83c463);
  static final _tuftPaint = Paint()..color = const Color(0xff5d9e34);
  static final _tuft = Path()
    ..addPolygon(const [
      Offset(-0.14, 0),
      Offset(-0.17, -0.22),
      Offset(-0.06, -0.11),
      Offset(0, -0.29),
      Offset(0.07, -0.11),
      Offset(0.18, -0.21),
      Offset(0.13, 0),
    ], true);

  Body _createGround(World world) {
    final ground = world.createBody(
      BodyDef(position: Vector2(startX, 0), userData: DirtHills.definition),
    );
    for (final bank in _shape.banks) {
      final chain = ChainShape()
        ..createChain([for (final p in bank) Vector2(p.dx, p.dy)]);
      if (bank.first.dx == 0 && startX > 0) {
        chain.prevVertex = Vector2(-0.45, 0);
      }
      if (bank.last.dx == DirtHills.sectionLength) {
        chain.nextVertex = Vector2(36.45, 0);
      }
      ground.createFixture(
        FixtureDef(chain, friction: DirtHills.definition.surfaceGrip),
      );
    }
    if (startX == 0) {
      final wall = PolygonShape()
        ..setAsBox(
          _startingBarrier.width / 2,
          _startingBarrier.height / 2,
          Vector2(_startingBarrier.center.dx, _startingBarrier.center.dy),
          0,
        );
      ground.createFixture(FixtureDef(wall));
    }
    return ground;
  }

  void render(Canvas canvas, {bool drawRestingBridge = true}) {
    canvas.save();
    canvas.translate(startX, 0);
    for (final bank in _shape.banks) {
      final left = bank.first.dx;
      final width = bank.last.dx - left;
      if (width >= 20) _drawTree(canvas, left + width * 0.11, 0.028);
      _drawTree(canvas, left + width * 0.28, 0.034);
      if (width >= 12) _drawTree(canvas, left + width * 0.48, 0.03);
      _drawTree(canvas, left + width * 0.72, 0.042);
      if (width >= 20) _drawTree(canvas, left + width * 0.88, 0.032);
      _drawBush(canvas, left + width * 0.16, 0.75);
      _drawBush(canvas, left + width * 0.39, 1.0);
      if (width >= 12) _drawBush(canvas, left + width * 0.57, 0.85);
      _drawBush(canvas, left + width * 0.82, 0.9);
    }
    for (final (:surface, :soil) in _shape.paths) {
      canvas.drawPath(soil, _soilPaint);
      canvas.save();
      canvas.clipPath(soil);
      for (var i = 0; i < _layers.length; i++) {
        canvas.save();
        canvas.translate(0, 0.55 + i * 0.78);
        canvas.drawPath(surface, _layers[i]);
        canvas.restore();
      }
      for (var x = 1.4; x < 36; x += 2.85) {
        final y = _shape.heightAt(x);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, y + 0.55 + (x % 1)),
            width: 0.23,
            height: 0.13,
          ),
          _pebble,
        );
      }
      canvas.restore();
      canvas.drawPath(surface, _grass);
      canvas.translate(0, -0.055);
      canvas.drawPath(surface, _shine);
      canvas.translate(0, 0.055);
    }
    for (final bank in _shape.banks) {
      for (var x = bank.first.dx + 1.1; x < bank.last.dx - 0.4; x += 4.3) {
        canvas.save();
        canvas.translate(x, _shape.heightAt(x) - 0.07);
        canvas.drawPath(_tuft, _tuftPaint);
        canvas.restore();
      }
    }
    if (_shape.gap case (final left, final right) when drawRestingBridge) {
      final count = _shape.long ? 12 : 8;
      final width = (right.dx - left.dx) / count;
      for (var i = 0; i < count; i++) {
        canvas.save();
        canvas.translate(left.dx + (i + 0.5) * width, left.dy);
        DirtHills._drawPlank(canvas, width / 2);
        canvas.restore();
      }
    }
    if (startX == 0) canvas.drawRect(_startingBarrier, _barrierPaint);
    canvas.restore();
  }

  void _drawTree(Canvas canvas, double x, double scale) {
    canvas.save();
    canvas.translate(x, _shape.heightAt(x));
    canvas.scale(scale);
    canvas.drawPath(_trunk, _barrierPaint);
    canvas.drawCircle(const Offset(-17, -50), 19, _darkLeaves);
    canvas.drawCircle(const Offset(16, -52), 19, _darkLeaves);
    canvas.drawCircle(const Offset(0, -68), 25, _leaves);
    canvas.drawCircle(const Offset(-8, -76), 9, _leafHighlight);
    canvas.restore();
  }

  void _drawBush(Canvas canvas, double x, double scale) {
    canvas.save();
    canvas.translate(x, _shape.heightAt(x));
    canvas.scale(scale);
    canvas.drawCircle(const Offset(-0.4, -0.1), 0.36, _darkLeaves);
    canvas.drawCircle(const Offset(0.4, -0.1), 0.32, _darkLeaves);
    canvas.drawCircle(const Offset(0, -0.22), 0.46, _leaves);
    canvas.restore();
  }
}
