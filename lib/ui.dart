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
  final Future<void> Function() onStop, onSnooze;
  const AdhanScreen({super.key, required this.name, required this.onStop, required this.onSnooze});

  Widget _button(BuildContext context, String label, Color bg, Color fg,
          Future<void> Function() action) =>
      Expanded(
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: bg, foregroundColor: fg,
              minimumSize: const Size.fromHeight(96)),
          onPressed: () async {
            await action();
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(label, style: const TextStyle(fontSize: 22)),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: PatternBackground(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const Spacer(flex: 3),
              Text(
                  MaterialLocalizations.of(context)
                      .formatTimeOfDay(TimeOfDay.now()),
                  style: const TextStyle(fontSize: 72, color: blue)),
              const SizedBox(height: 24),
              Text('$name adhan', style: const TextStyle(fontSize: 28)),
              const Spacer(flex: 2),
              Row(children: [
                _button(context, 'Snooze', const Color(0xFFD6E6F8), blue, onSnooze),
                const SizedBox(width: 8),
                _button(context, 'Stop', blue, Colors.white, onStop),
              ]),
              const SizedBox(height: 48),
            ]),
          ),
        ),
      );
}
