import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

import '../../model/terrain.dart';
import 'terrain.dart';

class DirtHills implements Terrain {
  const DirtHills();

  static const definition = TerrainDefinition(
    id: TerrainId.dirtHills,
    surfaceGrip: 1,
    rollingResistance: 0,
  );

  static const sectionLength = 36.0;
  static const _profiles = <List<Offset>>[
    [
      Offset(0, 0),
      Offset(8, 0),
      Offset(12, -0.6),
      Offset(18, -2.6),
      Offset(22, -3),
      Offset(26, -2),
      Offset(32, 0),
      Offset(sectionLength, 0),
    ],
    [
      Offset(0, 0),
      Offset(3, 0),
      Offset(8, 1.7),
      Offset(13, 2.1),
      Offset(18, 0.8),
      Offset(23, -1.8),
      Offset(27, -2.1),
      Offset(33, 0),
      Offset(sectionLength, 0),
    ],
    [
      Offset(0, 0),
      Offset(3, 0),
      Offset(8, -1.4),
      Offset(14, -4.2),
      Offset(18, -4.7),
      Offset(22, -4),
      Offset(28, -1.5),
      Offset(33, 0),
      Offset(sectionLength, 0),
    ],
    [
      Offset(0, 0),
      Offset(3, 0),
      Offset(8, -1.7),
      Offset(11, -1.9),
      Offset(16, 0.5),
      Offset(20, 0.8),
      Offset(25, -1.1),
      Offset(29, -1.2),
      Offset(33, 0),
      Offset(sectionLength, 0),
    ],
  ];

  static int get sectionCount => _profiles.length;

  @override
  Vector2 get spawnPosition => Vector2(3, -1.2);

  @override
  int sectionIndexAt(double x) => x <= 0 ? 0 : (x / sectionLength).floor();

  @override
  double surfaceYAt(double x) {
    final index = sectionIndexAt(x);
    final profile = _profiles[index % _profiles.length];
    final localX = (x - index * sectionLength).clamp(0.0, sectionLength);
    for (var vertex = 1; vertex < profile.length; vertex++) {
      final right = profile[vertex];
      if (localX <= right.dx) {
        final left = profile[vertex - 1];
        final fraction = (localX - left.dx) / (right.dx - left.dx);
        return left.dy + (right.dy - left.dy) * fraction;
      }
    }
    return profile.last.dy;
  }

  @override
  Body createSectionBody(World world, int index) =>
      section(index).createBody(world);

  @override
  void renderSection(Canvas canvas, int index) => section(index).render(canvas);

  DirtHillsSection section(int index) {
    RangeError.checkNotNegative(index, 'index');
    final profileIndex = index % _profiles.length;
    final previous = _profiles[(profileIndex - 1) % _profiles.length];
    final next = _profiles[(profileIndex + 1) % _profiles.length];
    return DirtHillsSection._(
      index * sectionLength,
      profileIndex,
      index == 0
          ? null
          : previous[previous.length - 2].translate(-sectionLength, 0),
      next[1].translate(sectionLength, 0),
    );
  }
}

class DirtHillsSection {
  const DirtHillsSection._(
    this.startX,
    this._profileIndex,
    this._previousGhostVertex,
    this._nextGhostVertex,
  );

  final double startX;
  final int _profileIndex;
  final Offset? _previousGhostVertex;
  final Offset _nextGhostVertex;

  List<Offset> get profile => DirtHills._profiles[_profileIndex];

  static const _startingBarrier = Rect.fromLTRB(0, -5, 0.2, 0.15);
  static final _barrierPaint = Paint()..color = const Color(0xff4f443b);
  static final _soilPaint = Paint()..color = const Color(0xff8b4e32);
  static final _stratumPaint = Paint()
    ..color = const Color(0xffb7784b)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.7;
  static final _surfacePaint = Paint()
    ..color = const Color(0xff635b31)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.15;

  static final _paths = [
    for (final profile in DirtHills._profiles) _buildPaths(profile),
  ];

  Body createBody(World world) {
    final chain = ChainShape()
      ..createChain([for (final point in profile) Vector2(point.dx, point.dy)])
      ..nextVertex = Vector2(_nextGhostVertex.dx, _nextGhostVertex.dy);
    // Adjacent chains use the neighboring vertices to smooth collision normals.
    if (_previousGhostVertex case final previous?) {
      chain.prevVertex = Vector2(previous.dx, previous.dy);
    }
    final body =
        world.createBody(
          BodyDef(position: Vector2(startX, 0), userData: DirtHills.definition),
        )..createFixture(
          FixtureDef(chain, friction: DirtHills.definition.surfaceGrip),
        );
    if (startX == 0) {
      final wall = PolygonShape()
        ..setAsBox(
          _startingBarrier.width / 2,
          _startingBarrier.height / 2,
          Vector2(_startingBarrier.center.dx, _startingBarrier.center.dy),
          0,
        );
      body.createFixture(FixtureDef(wall));
    }
    return body;
  }

  static ({Path surface, Path soil}) _buildPaths(List<Offset> profile) {
    final surface = Path()..moveTo(profile.first.dx, profile.first.dy);
    for (final point in profile.skip(1)) {
      surface.lineTo(point.dx, point.dy);
    }
    final soil = Path.from(surface)
      ..lineTo(DirtHills.sectionLength, 40)
      ..lineTo(0, 40)
      ..close();
    return (surface: surface, soil: soil);
  }

  void render(Canvas canvas) {
    final (:surface, :soil) = _paths[_profileIndex];
    canvas.save();
    canvas.translate(startX, 0);
    canvas.drawPath(soil, _soilPaint);
    canvas.save();
    canvas.clipPath(soil);
    canvas.translate(0, 0.65);
    canvas.drawPath(surface, _stratumPaint);
    canvas.restore();
    canvas.drawPath(surface, _surfacePaint);
    if (startX == 0) {
      canvas.drawRect(_startingBarrier, _barrierPaint);
    }
    canvas.restore();
  }
}
