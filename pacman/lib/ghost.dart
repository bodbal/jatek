// models/ghost.dart
// Ghost entity: position, AI movement, state (normal / frightened / eaten).

import 'dart:math';
import 'maze.dart';
import 'player.dart';

/// Ghost behavioral state.
enum GhostState {
  normal,      // Chasing or scattering
  frightened,  // Blue — Pac-Man can eat it
  eaten,       // Eyes only — returning to ghost house
}

/// Each ghost has a unique color and personality.
enum GhostPersonality {
  blinky, // Red  — always chases Pac-Man directly
  pinky,  // Pink — targets 4 tiles ahead of Pac-Man
  inky,   // Cyan — uses both Blinky and Pac-Man positions
  clyde,  // Orange — chases when far, scatters when close
}

class Ghost {
  final GhostPersonality personality;

  // ── Grid position ───────────────────────────
  int col;
  int row;
  double offsetX = 0;
  double offsetY = 0;

  // ── Movement ────────────────────────────────
  Direction currentDir;
  static const double normalSpeed  = 0.08;
  static const double frightenedSpeed = 0.05;
  static const double eatenSpeed   = 0.15;

  // ── State ───────────────────────────────────
  GhostState state = GhostState.normal;
  int frightenedTicksLeft = 0;
  static const int frightenedDuration = 200; // ticks

  // ── Scatter / chase timer ───────────────────
  int _scatterTicksLeft = 140;
  bool _scattering = true;

  // ── Respawn anchor inside ghost house ───────
  final int spawnCol;
  final int spawnRow;

  final Random _rng = Random();

  Ghost({
    required this.personality,
    required this.col,
    required this.row,
    required this.spawnCol,
    required this.spawnRow,
    this.currentDir = Direction.left,
  });

  // ── Public API ──────────────────────────────

  void update(Maze maze, Player player, Ghost? blinky) {
    if (state == GhostState.frightened) {
      frightenedTicksLeft--;
      if (frightenedTicksLeft <= 0) state = GhostState.normal;
    }

    // Advance scatter/chase timer.
    if (state == GhostState.normal) {
      _scatterTicksLeft--;
      if (_scatterTicksLeft <= 0) {
        _scattering = !_scattering;
        _scatterTicksLeft = _scattering ? 140 : 300;
      }
    }

    _move(maze, player, blinky);
  }

  void frighten() {
    if (state != GhostState.eaten) {
      state = GhostState.frightened;
      frightenedTicksLeft = frightenedDuration;
      // Reverse direction when frightened.
      currentDir = _opposite(currentDir);
    }
  }

  void eaten() {
    state = GhostState.eaten;
  }

  void resetToSpawn() {
    col = spawnCol;
    row = spawnRow;
    offsetX = 0;
    offsetY = 0;
    state = GhostState.normal;
    frightenedTicksLeft = 0;
    currentDir = Direction.left;
    _scattering = true;
    _scatterTicksLeft = 140;
  }

  // ── Movement internals ──────────────────────

  double get _speed {
    switch (state) {
      case GhostState.frightened: return frightenedSpeed;
      case GhostState.eaten:      return eatenSpeed;
      default:                    return normalSpeed;
    }
  }

  void _move(Maze maze, Player player, Ghost? blinky) {
    offsetX += currentDir.dx * _speed;
    offsetY += currentDir.dy * _speed;

    if (offsetX.abs() >= 1 || offsetY.abs() >= 1) {
      final targetCol = col + currentDir.dx;
      final targetRow = row + currentDir.dy;

      if (maze.isPassableForGhost(targetCol, targetRow)) {
        col = targetCol;
        row = targetRow;
      }
      offsetX = 0;
      offsetY = 0;

      // At each tile centre, choose the next direction.
      currentDir = _chooseNextDir(maze, player, blinky);
    }
  }

  /// Choose the best next direction based on personality and state.
  Direction _chooseNextDir(Maze maze, Player player, Ghost? blinky) {
    if (state == GhostState.frightened) {
      return _randomDir(maze);
    }

    if (state == GhostState.eaten) {
      // Head back to spawn.
      return _dirTowards(maze, spawnCol, spawnRow, forGhost: true);
    }

    // Return to normal from eaten state when at spawn.
    if (col == spawnCol && row == spawnRow && state == GhostState.eaten) {
      state = GhostState.normal;
    }

    if (_scattering) {
      return _scatterDir(maze);
    }

    return _chaseDir(maze, player, blinky);
  }

  /// Each ghost has a fixed scatter corner.
  Direction _scatterDir(Maze maze) {
    int targetCol, targetRow;
    switch (personality) {
      case GhostPersonality.blinky: targetCol = 17; targetRow = 0;  break;
      case GhostPersonality.pinky:  targetCol = 1;  targetRow = 0;  break;
      case GhostPersonality.inky:   targetCol = 17; targetRow = 20; break;
      case GhostPersonality.clyde:  targetCol = 1;  targetRow = 20; break;
    }
    return _dirTowards(maze, targetCol, targetRow, forGhost: true);
  }

  /// Each ghost has a unique chase target.
  Direction _chaseDir(Maze maze, Player player, Ghost? blinky) {
    int targetCol, targetRow;
    switch (personality) {
      case GhostPersonality.blinky:
        // Direct chase.
        targetCol = player.col;
        targetRow = player.row;
        break;
      case GhostPersonality.pinky:
        // 4 tiles ahead of Pac-Man.
        targetCol = player.col + player.currentDir.dx * 4;
        targetRow = player.row + player.currentDir.dy * 4;
        break;
      case GhostPersonality.inky:
        // Vector between Blinky and 2 tiles ahead of Pac-Man, then double it.
        final pivotCol = player.col + player.currentDir.dx * 2;
        final pivotRow = player.row + player.currentDir.dy * 2;
        final bCol = blinky?.col ?? 9;
        final bRow = blinky?.row ?? 8;
        targetCol = pivotCol + (pivotCol - bCol);
        targetRow = pivotRow + (pivotRow - bRow);
        break;
      case GhostPersonality.clyde:
        // Chases when >8 tiles away, otherwise scatters.
        final dist = _dist(col, row, player.col, player.row);
        if (dist > 8) {
          targetCol = player.col;
          targetRow = player.row;
        } else {
          targetCol = 1;
          targetRow = 20;
        }
        break;
    }
    return _dirTowards(maze, targetCol, targetRow, forGhost: true);
  }

  /// Pick the direction (no U-turn) that minimises distance to [targetCol, targetRow].
  Direction _dirTowards(Maze maze, int targetCol, int targetRow,
      {required bool forGhost}) {
    final candidates = [
      Direction.up,
      Direction.down,
      Direction.left,
      Direction.right,
    ];

    Direction? best;
    double bestDist = double.infinity;

    for (final d in candidates) {
      if (d == _opposite(currentDir)) continue; // no U-turn
      final nc = col + d.dx;
      final nr = row + d.dy;
      final passable = forGhost
          ? maze.isPassableForGhost(nc, nr)
          : maze.isPassable(nc, nr);
      if (!passable) continue;
      final dist = _dist(nc, nr, targetCol, targetRow);
      if (dist < bestDist) {
        bestDist = dist;
        best = d;
      }
    }

    return best ?? _randomDir(maze);
  }

  Direction _randomDir(Maze maze) {
    final options = [
      Direction.up,
      Direction.down,
      Direction.left,
      Direction.right,
    ].where((d) {
      if (d == _opposite(currentDir)) return false;
      return maze.isPassableForGhost(col + d.dx, row + d.dy);
    }).toList();

    if (options.isEmpty) return _opposite(currentDir);
    return options[_rng.nextInt(options.length)];
  }

  static Direction _opposite(Direction d) {
    switch (d) {
      case Direction.up:    return Direction.down;
      case Direction.down:  return Direction.up;
      case Direction.left:  return Direction.right;
      case Direction.right: return Direction.left;
      default:              return Direction.none;
    }
  }

  static double _dist(int c1, int r1, int c2, int r2) {
    final dc = c2 - c1, dr = r2 - r1;
    return sqrt(dc * dc + dr * dr);
  }

  double get renderCol => col + offsetX;
  double get renderRow => row + offsetY;
}
