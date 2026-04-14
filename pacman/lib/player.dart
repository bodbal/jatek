// models/player.dart
// Pac-Man player character: position, direction, movement, animation.

import 'dart:math';
import 'maze.dart';

/// The four cardinal directions Pac-Man can move.
enum Direction { up, down, left, right, none }

/// Extension to get the (dx, dy) vector for a direction.
extension DirectionVector on Direction {
  int get dx {
    switch (this) {
      case Direction.left:  return -1;
      case Direction.right: return  1;
      default:              return  0;
    }
  }
  int get dy {
    switch (this) {
      case Direction.up:   return -1;
      case Direction.down: return  1;
      default:             return  0;
    }
  }
}

class Player {
  // ── Position ────────────────────────────────
  /// Grid column (integer tile coordinates).
  int col;
  /// Grid row.
  int row;

  /// Sub-tile offset in [0, 1) for smooth interpolation between tiles.
  double offsetX = 0;
  double offsetY = 0;

  // ── Direction ───────────────────────────────
  Direction currentDir = Direction.none;
  /// Input direction queued by the player; applied when the move is legal.
  Direction nextDir = Direction.none;

  // ── Animation ───────────────────────────────
  /// Mouth-open angle in radians (animated back and forth).
  double mouthAngle = 0.3;
  double _mouthDelta = 0.12;

  // ── Speed ───────────────────────────────────
  /// Fraction of a tile Pac-Man moves per game tick.
  static const double speed = 0.12;

  // ── Progress ────────────────────────────────
  int score = 0;
  int lives = 3;

  Player({required this.col, required this.row});

  /// Update player state each game tick.
  /// [maze] is used for collision detection.
  void update(Maze maze) {
    _tryChangeDirection(maze);
    _move(maze);
    _animateMouth();
  }

  /// Attempt to switch to the queued direction if the path is clear.
  void _tryChangeDirection(Maze maze) {
    if (nextDir == Direction.none) return;
    final newCol = col + nextDir.dx;
    final newRow = row + nextDir.dy;
    // Allow direction change when the player is aligned to the grid center.
    if (offsetX.abs() < speed * 2 && offsetY.abs() < speed * 2) {
      if (maze.isPassable(newCol, newRow)) {
        currentDir = nextDir;
        nextDir = Direction.none;
        // Snap to grid when changing direction.
        offsetX = 0;
        offsetY = 0;
      }
    }
  }

  void _move(Maze maze) {
    if (currentDir == Direction.none) return;

    final targetCol = col + currentDir.dx;
    final targetRow = row + currentDir.dy;

    // Move towards the next tile.
    offsetX += currentDir.dx * speed;
    offsetY += currentDir.dy * speed;

    // When we reach the next tile centre (offset ≥ 1 or ≤ -1), advance.
    if (offsetX.abs() >= 1 || offsetY.abs() >= 1) {
      if (maze.isPassable(targetCol, targetRow)) {
        col = targetCol;
        row = targetRow;
        offsetX = 0;
        offsetY = 0;

        // Tunnel wrap (row 11, the open-corridor row in the layout).
        if (col < 0) col = maze.cols - 1;
        if (col >= maze.cols) col = 0;
      } else {
        // Hit a wall — stop and snap back.
        offsetX = 0;
        offsetY = 0;
        currentDir = Direction.none;
      }
    }
  }

  void _animateMouth() {
    mouthAngle += _mouthDelta;
    if (mouthAngle > 0.7 || mouthAngle < 0.05) _mouthDelta = -_mouthDelta;
  }

  /// Returns the precise pixel-space position (0..cols, 0..rows) for rendering.
  double get renderCol => col + offsetX;
  double get renderRow => row + offsetY;

  /// Rotation angle for the mouth based on current direction.
  double get rotationAngle {
    switch (currentDir) {
      case Direction.right: return 0;
      case Direction.down:  return pi / 2;
      case Direction.left:  return pi;
      case Direction.up:    return -pi / 2;
      default:              return 0;
    }
  }

  void reset(int startCol, int startRow) {
    col = startCol;
    row = startRow;
    offsetX = 0;
    offsetY = 0;
    currentDir = Direction.none;
    nextDir = Direction.none;
    mouthAngle = 0.3;
    _mouthDelta = 0.12;
  }
}
