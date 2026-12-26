import 'dart:math';
import 'package:flutter/material.dart';

const blue = Color(0xFF14508C);
final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
  scaffoldBackgroundColor: const Color(0xFFF5F9FF),
  cardTheme: const CardThemeData(color: Colors.white),
);

/// Repeating eight-pointed stars (two overlapping squares).
class StarPainter extends CustomPainter {
  final Color color;
  StarPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.stroke;
    canvas.clipRect(Offset.zero & size);
    const r = Rect.fromLTWH(-17, -17, 34, 34);
    for (var x = 0.0; x < size.width + 48; x += 48) {
      for (var y = 0.0; y < size.height + 48; y += 48) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawRect(r, paint);
        canvas.rotate(pi / 4);
        canvas.drawRect(r, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(StarPainter old) => old.color != color;
}

class PatternBackground extends StatelessWidget {
  final Widget child;
  const PatternBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: StarPainter(blue.withValues(alpha: 0.08)),
      child: SafeArea(child: child));
}

class NextCard extends StatelessWidget {
  final String name, time, left;
  const NextCard({super.key, required this.name, required this.time, required this.left});
  @override
  Widget build(BuildContext context) => Card(
        color: blue,
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: StarPainter(Colors.white24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: DefaultTextStyle(
              style: const TextStyle(color: Colors.white, fontSize: 18),
              child: Column(children: [
                Text('Next: $name at $time'),
                Text(left, style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold)),
              ]),
            ),
          ),
        ),
      );
}

class AdhanScreen extends StatelessWidget {
  final String name;
  final Future<void> Function() onStop;
  const AdhanScreen({super.key, required this.name, required this.onStop});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: PatternBackground(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.mosque, size: 96, color: blue),
              Text(name, style: const TextStyle(fontSize: 48, color: blue)),
              const Text('It is time for prayer'),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () async {
                  await onStop();
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Stop'),
              ),
            ]),
          ),
        ),
      );
}
