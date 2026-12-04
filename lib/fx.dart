import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

/// Sons du jeu (fichiers dans assets/sounds). Ne plante jamais si le son est indisponible.
class Sfx {
  static bool on = true;
  static Future<void> play(String name) async {
    if (!on) return;
    try {
      final p = AudioPlayer();
      p.onPlayerComplete.first.then((_) => p.dispose());
      await p.play(AssetSource('sounds/$name.wav'), volume: .8);
    } catch (_) {}
  }
}

/// Pluie de confettis pour une victoire.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  static final _rnd = math.Random(7);
  final _parts = List.generate(
      70,
      (i) => (
            x: _rnd.nextDouble(),
            speed: .6 + _rnd.nextDouble() * .8,
            drift: (_rnd.nextDouble() - .5) * .25,
            size: 5.0 + _rnd.nextDouble() * 6,
            spin: _rnd.nextDouble() * 6,
            color: const [Color(0xFFD9A441), Color(0xFF22C55E), Color(0xFF1E88E5), Color(0xFFE53935), Color(0xFFFDD835)][i % 5],
          ));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_c.value, _parts), size: Size.infinite),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.parts);
  final double t;
  final List<({double x, double speed, double drift, double size, double spin, Color color})> parts;
  @override
  void paint(Canvas canvas, Size s) {
    for (final p in parts) {
      final y = -20 + (s.height + 40) * (t * p.speed);
      if (y > s.height) continue;
      final x = s.width * (p.x + p.drift * math.sin(t * 8 + p.spin));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 10 * p.speed + p.spin);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * .55),
          Paint()..color = p.color.withValues(alpha: (1 - t * .6).clamp(0.0, 1.0)));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
