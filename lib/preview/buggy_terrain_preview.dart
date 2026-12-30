import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../game/terrains/dirt_hills.dart';
import '../game/vehicles/lightweight_buggy.dart';

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BuggyTerrainPreview(),
    ),
  );
}

class BuggyTerrainPreview extends StatefulWidget {
  const BuggyTerrainPreview({super.key});

  @override
  State<BuggyTerrainPreview> createState() => _BuggyTerrainPreviewState();
}

class _BuggyTerrainPreviewState extends State<BuggyTerrainPreview> {
  static const _track = DirtHills();
  final _buggy = LightweightBuggy.spawn(
    World(Vector2.zero()),
    Vector2(1.5, -LightweightBuggy.definition.centerOfGravityHeight),
  );
  int _sectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final sectionCount = DirtHills.sectionCount;
    return Scaffold(
      appBar: AppBar(title: const Text('Buggy and dirt hills preview')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: FittedBox(
                  child: CustomPaint(
                    size: const Size(720, 240),
                    painter: _SectionPainter(
                      _track.section(_sectionIndex),
                      _buggy,
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                textDirection: TextDirection.ltr,
                children: [
                  IconButton(
                    tooltip: 'Previous section',
                    onPressed: _sectionIndex == 0
                        ? null
                        : () => setState(() => _sectionIndex--),
                    icon: const Icon(Icons.arrow_left),
                  ),
                  Text('${_sectionIndex + 1} / $sectionCount'),
                  IconButton(
                    tooltip: 'Next section',
                    onPressed: _sectionIndex == sectionCount - 1
                        ? null
                        : () => setState(() => _sectionIndex++),
                    icon: const Icon(Icons.arrow_right),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionPainter extends CustomPainter {
  const _SectionPainter(this.section, this.buggy);

  final DirtHillsSection section;
  final LightweightBuggy buggy;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    canvas.drawRect(bounds, Paint()..color = const Color(0xffd9edf5));
    canvas.translate(0, size.height * 0.58);
    canvas.scale(size.width / DirtHills.sectionLength);
    canvas.save();
    canvas.translate(-section.startX, 0);
    section.render(canvas);
    canvas.restore();
    buggy.render(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SectionPainter oldDelegate) =>
      section.startX != oldDelegate.section.startX ||
      buggy != oldDelegate.buggy;
}
