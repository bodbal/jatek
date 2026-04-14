// ui/game_painter.dart
// CustomPainter that renders the entire game world each frame.

import 'dart:math';
import 'package:flutter/material.dart';
import './maze.dart';
import './player.dart';
import './ghost.dart';
import './game_controller.dart';

class GamePainter extends CustomPainter {
  final GameController controller;
  final double tileSize;

  GamePainter({required this.controller, required this.tileSize});

  // ── Paints ───────────────────────────────────
  final Paint _wallPaint = Paint()
    ..color = const Color(0xFF1A1AFF) // classic blue walls
    ..style = PaintingStyle.fill;

  final Paint _wallBorderPaint = Paint()
    ..color = const Color(0xFF4444FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  final Paint _dotPaint = Paint()
    ..color = const Color(0xFFFFB8AE)
    ..style = PaintingStyle.fill;

  final Paint _powerPelletPaint = Paint()
    ..color = const Color(0xFFFFB8AE)
    ..style = PaintingStyle.fill;

  final Paint _pacmanPaint = Paint()
    ..color = const Color(0xFFFFFF00)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final maze = controller.maze;

    // Draw background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.black,
    );

    // Draw each tile.
    for (int r = 0; r < maze.rows; r++) {
      for (int c = 0; c < maze.cols; c++) {
        final tile = maze.grid[r][c];
        final rect = Rect.fromLTWH(
          c * tileSize, r * tileSize, tileSize, tileSize);

        switch (tile) {
          case TileType.wall:
            canvas.drawRect(rect, _wallPaint);
            canvas.drawRect(rect, _wallBorderPaint);
            break;
          case TileType.dot:
            final center = Offset(
              c * tileSize + tileSize / 2,
              r * tileSize + tileSize / 2,
            );
            canvas.drawCircle(center, tileSize * 0.1, _dotPaint);
            break;
          case TileType.powerPellet:
            final center = Offset(
              c * tileSize + tileSize / 2,
              r * tileSize + tileSize / 2,
            );
            // Animate power pellet size slightly using a simple sine wave.
            final pulse = 0.22 + 0.06 * sin(DateTime.now().millisecondsSinceEpoch / 200.0);
            canvas.drawCircle(center, tileSize * pulse, _powerPelletPaint);
            break;
          case TileType.ghostHouse:
            // Draw ghost house floor in a dark grey.
            canvas.drawRect(
              rect,
              Paint()..color = const Color(0xFF1A0030),
            );
            break;
          default:
            break;
        }
      }
    }

    // Draw ghost house door (a pink horizontal line).
    canvas.drawLine(
      Offset(7 * tileSize, 8 * tileSize),
      Offset(12 * tileSize, 8 * tileSize),
      Paint()
        ..color = const Color(0xFFFF88CC)
        ..strokeWidth = 2,
    );

    // Draw ghosts.
    for (final ghost in controller.ghosts) {
      _drawGhost(canvas, ghost);
    }

    // Draw Pac-Man.
    _drawPacman(canvas, controller.player);
  }

  // ── Pac-Man rendering ────────────────────────

  void _drawPacman(Canvas canvas, Player player) {
    final cx = player.renderCol * tileSize + tileSize / 2;
    final cy = player.renderRow * tileSize + tileSize / 2;
    final radius = tileSize * 0.45;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(player.rotationAngle);

    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final startAngle = player.mouthAngle;
    final sweepAngle = 2 * pi - startAngle * 2;

    canvas.drawArc(rect, startAngle, sweepAngle, true, _pacmanPaint);
    canvas.restore();
  }

  // ── Ghost rendering ──────────────────────────

  void _drawGhost(Canvas canvas, Ghost ghost) {
    final cx = ghost.renderCol * tileSize + tileSize / 2;
    final cy = ghost.renderRow * tileSize + tileSize / 2;
    final r  = tileSize * 0.44;

    Color bodyColor;
    if (ghost.state == GhostState.eaten) {
      // Just draw eyes when eaten (returning to house).
      _drawGhostEyes(canvas, cx, cy, r, Colors.white);
      return;
    } else if (ghost.state == GhostState.frightened) {
      // Flicker: alternate blue / white near the end.
      if (controller.ghostFlicker &&
          (DateTime.now().millisecondsSinceEpoch ~/ 120) % 2 == 0) {
        bodyColor = Colors.white;
      } else {
        bodyColor = const Color(0xFF2020CC);
      }
    } else {
      bodyColor = _ghostColor(ghost.personality);
    }

    final paint = Paint()..color = bodyColor;
    final path = _ghostBodyPath(cx, cy, r);
    canvas.drawPath(path, paint);

    // Eyes.
    if (ghost.state != GhostState.frightened) {
      _drawGhostEyes(canvas, cx, cy, r, bodyColor);
    } else {
      // Frightened face (two dots + wavy mouth).
      _drawFrightenedFace(canvas, cx, cy, r);
    }
  }

  /// Builds the classic ghost silhouette: dome top + scalloped bottom.
  Path _ghostBodyPath(double cx, double cy, double r) {
    final path = Path();
    // Dome.
    path.addArc(
      Rect.fromCircle(center: Offset(cx, cy - r * 0.1), radius: r),
      pi, pi,
    );
    // Body sides down.
    final bottom = cy + r * 0.9;
    path.lineTo(cx + r, bottom);

    // Scalloped bottom: 3 bumps.
    final bumpR = r / 3;
    for (int i = 2; i >= 0; i--) {
      final bx = cx - r + (2 * i + 1) * bumpR;
      path.arcToPoint(
        Offset(bx - bumpR, bottom),
        radius: Radius.circular(bumpR),
        clockwise: true,
      );
    }

    path.lineTo(cx - r, cy - r * 0.1);
    path.close();
    return path;
  }

  void _drawGhostEyes(
      Canvas canvas, double cx, double cy, double r, Color bodyColor) {
    const eyeWhite = Colors.white;
    const eyePupil = Colors.blue;

    // Left eye.
    final lx = cx - r * 0.3;
    final ey = cy - r * 0.1;
    canvas.drawCircle(Offset(lx, ey), r * 0.2, Paint()..color = eyeWhite);
    canvas.drawCircle(Offset(lx + r * 0.05, ey), r * 0.12,
        Paint()..color = eyePupil);

    // Right eye.
    final rx = cx + r * 0.3;
    canvas.drawCircle(Offset(rx, ey), r * 0.2, Paint()..color = eyeWhite);
    canvas.drawCircle(Offset(rx + r * 0.05, ey), r * 0.12,
        Paint()..color = eyePupil);
  }

  void _drawFrightenedFace(
      Canvas canvas, double cx, double cy, double r) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Two white dot eyes.
    canvas.drawCircle(Offset(cx - r * 0.25, cy - r * 0.15), r * 0.1, p);
    canvas.drawCircle(Offset(cx + r * 0.25, cy - r * 0.15), r * 0.1, p);

    // Wavy mouth.
    final mp = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..moveTo(cx - r * 0.3, cy + r * 0.2);
    path.quadraticBezierTo(
        cx - r * 0.15, cy + r * 0.35, cx, cy + r * 0.2);
    path.quadraticBezierTo(
        cx + r * 0.15, cy + r * 0.05, cx + r * 0.3, cy + r * 0.2);
    canvas.drawPath(path, mp);
  }

  Color _ghostColor(GhostPersonality p) {
    switch (p) {
      case GhostPersonality.blinky: return const Color(0xFFFF0000); // red
      case GhostPersonality.pinky:  return const Color(0xFFFFB8FF); // pink
      case GhostPersonality.inky:   return const Color(0xFF00FFFF); // cyan
      case GhostPersonality.clyde:  return const Color(0xFFFFB852); // orange
    }
  }

  @override
  bool shouldRepaint(GamePainter oldDelegate) => true;
}
