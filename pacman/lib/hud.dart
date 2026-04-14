// ui/hud.dart
// Heads-up display: score, high score, lives, level, and overlays.

import 'package:flutter/material.dart';
import './game_controller.dart';

class HUD extends StatelessWidget {
  final GameController controller;

  const HUD({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Score.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SCORE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  letterSpacing: 2,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                '${controller.score}'.padLeft(6, '0'),
                style: const TextStyle(
                  color: Color(0xFFFFFF00),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),

          // Level + lives.
          Column(
            children: [
              Text(
                'LEVEL ${controller.level}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: List.generate(
                  controller.player.lives.clamp(0, 5),
                  (_) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _miniPacman(),
                  ),
                ),
              ),
            ],
          ),

          // High score.
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'BEST',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  letterSpacing: 2,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                '${controller.highScore}'.padLeft(6, '0'),
                style: const TextStyle(
                  color: Color(0xFFFFAA00),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniPacman() {
    return CustomPaint(
      size: const Size(14, 14),
      painter: _MiniPacmanPainter(),
    );
  }
}

class _MiniPacmanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFFF00);
    canvas.drawArc(
      Rect.fromLTWH(0, 0, size.width, size.height),
      0.3,
      5.68,
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(_MiniPacmanPainter old) => false;
}

/// Overlay shown when the game is in the READY state.
class ReadyOverlay extends StatelessWidget {
  final VoidCallback onStart;

  const ReadyOverlay({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return _OverlayBase(
      children: [
        const Text(
          'PAC-MAN',
          style: TextStyle(
            color: Color(0xFFFFFF00),
            fontSize: 36,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '● 10 pts   ◉ 50 pts',
          style: TextStyle(color: Colors.white70, fontSize: 12,
              fontFamily: 'monospace'),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: onStart,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFFF00),
            foregroundColor: Colors.black,
            textStyle: const TextStyle(
                fontFamily: 'monospace', fontWeight: FontWeight.bold),
          ),
          child: const Text('START GAME'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Swipe or use arrow keys to move',
          style: TextStyle(color: Colors.white38, fontSize: 11,
              fontFamily: 'monospace'),
        ),
      ],
    );
  }
}

/// Overlay shown on game over.
class GameOverOverlay extends StatelessWidget {
  final int score;
  final int highScore;
  final VoidCallback onRestart;

  const GameOverOverlay({
    super.key,
    required this.score,
    required this.highScore,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return _OverlayBase(
      children: [
        const Text(
          'GAME OVER',
          style: TextStyle(
            color: Color(0xFFFF2222),
            fontSize: 32,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'SCORE: ${'$score'.padLeft(6, '0')}',
          style: const TextStyle(
              color: Color(0xFFFFFF00), fontSize: 18, fontFamily: 'monospace'),
        ),
        if (score >= highScore && score > 0)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              '★ NEW HIGH SCORE ★',
              style: TextStyle(
                  color: Color(0xFFFFAA00),
                  fontSize: 13,
                  fontFamily: 'monospace'),
            ),
          ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: onRestart,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFFF00),
            foregroundColor: Colors.black,
            textStyle: const TextStyle(
                fontFamily: 'monospace', fontWeight: FontWeight.bold),
          ),
          child: const Text('PLAY AGAIN'),
        ),
      ],
    );
  }
}

/// Overlay shown between levels.
class LevelCompleteOverlay extends StatelessWidget {
  final int level;

  const LevelCompleteOverlay({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    return _OverlayBase(
      children: [
        const Text(
          'LEVEL CLEAR!',
          style: TextStyle(
            color: Color(0xFF00FF88),
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'GET READY FOR LEVEL $level',
          style: const TextStyle(
              color: Colors.white, fontSize: 14, fontFamily: 'monospace'),
        ),
      ],
    );
  }
}

/// Paused overlay.
class PausedOverlay extends StatelessWidget {
  final VoidCallback onResume;

  const PausedOverlay({super.key, required this.onResume});

  @override
  Widget build(BuildContext context) {
    return _OverlayBase(
      children: [
        const Text(
          'PAUSED',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: onResume,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFFF00),
            foregroundColor: Colors.black,
          ),
          child: const Text('RESUME', style: TextStyle(fontFamily: 'monospace')),
        ),
      ],
    );
  }
}

/// Shared semi-transparent overlay base.
class _OverlayBase extends StatelessWidget {
  final List<Widget> children;

  const _OverlayBase({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.75),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }
}
