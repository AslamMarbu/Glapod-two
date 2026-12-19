import 'package:flutter/material.dart';

class BalloonPalette {
  final Color fill;
  final Color highlight;
  final Color shadow;
  final Color confetti;

  const BalloonPalette({
    required this.fill,
    required this.highlight,
    required this.shadow,
    required this.confetti,
  });
}

const List<BalloonPalette> kBalloonPalettes = [
  // Coral Red
  BalloonPalette(
    fill: Color(0xFFFF5A5F),
    highlight: Color(0xFFFF9AA0),
    shadow: Color(0xFFD9383E),
    confetti: Color(0xFFFF5A5F),
  ),
  // Sunny Amber
  BalloonPalette(
    fill: Color(0xFFF59E0B),
    highlight: Color(0xFFFCD34D),
    shadow: Color(0xFFD97706),
    confetti: Color(0xFFFBBF24),
  ),
  // Meadow Green
  BalloonPalette(
    fill: Color(0xFF22C55E),
    highlight: Color(0xFF86EFAC),
    shadow: Color(0xFF15803D),
    confetti: Color(0xFF4ADE80),
  ),
  // Sky Cobalt
  BalloonPalette(
    fill: Color(0xFF3B82F6),
    highlight: Color(0xFF93C5FD),
    shadow: Color(0xFF1D4ED8),
    confetti: Color(0xFF60A5FA),
  ),
  // Berry Plum
  BalloonPalette(
    fill: Color(0xFFA855F7),
    highlight: Color(0xFFD8B4FE),
    shadow: Color(0xFF7E22CE),
    confetti: Color(0xFFC084FC),
  ),
  // Tangerine
  BalloonPalette(
    fill: Color(0xFFF97316),
    highlight: Color(0xFFFDBA74),
    shadow: Color(0xFFC2410C),
    confetti: Color(0xFFFB923C),
  ),
];

class BalloonEntity {
  final int id;
  final String letter;
  double x;
  final double baseX;
  double y;
  final double rx;
  final double ry;
  final double speed;
  final double swayAmp;
  final double swayFreq;
  final double phase;
  final BalloonPalette palette;
  double spawnScale;
  double wobbleTimer;
  double wrongFlash;

  BalloonEntity({
    required this.id,
    required this.letter,
    required this.x,
    required this.baseX,
    required this.y,
    required this.rx,
    required this.ry,
    required this.speed,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.palette,
    this.spawnScale = 0.35,
    this.wobbleTimer = 0.0,
    this.wrongFlash = 0.0,
  });
}

enum ParticleShape { shard, dot, star }

class PopParticle {
  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final Color color;
  double alpha;
  double life;
  final double maxLife;
  double rotation;
  final double vRot;
  final ParticleShape shape;

  PopParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.alpha = 1.0,
    this.life = 0.0,
    required this.maxLife,
    required this.rotation,
    required this.vRot,
    required this.shape,
  });
}

class FloatingTextPopup {
  final double x;
  double y;
  final String text;
  final Color color;
  double alpha;
  double life;

  FloatingTextPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    this.alpha = 1.0,
    this.life = 0.0,
  });
}

class AutoPopEvent {
  final int key;
  final String letter;
  final int penaltyPoints;

  const AutoPopEvent({
    required this.key,
    required this.letter,
    required this.penaltyPoints,
  });
}
