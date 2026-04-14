// game/game_controller.dart
// Central game controller: owns all entities, runs the game loop, and
// exposes state to the UI via a ChangeNotifier.

import 'dart:async';
import 'package:flutter/foundation.dart';
import './maze.dart';
import './player.dart';
import './ghost.dart';

enum GameState { ready, playing, paused, gameOver, levelComplete }

class GameController extends ChangeNotifier {
  // ── Maze dimensions ─────────────────────────
  static const int cols = 19;
  static const int rows = 21;

  // ── Spawn positions ─────────────────────────
  static const int playerStartCol = 9;
  static const int playerStartRow = 15;

  // ── Entities ─────────────────────────────────
  late Maze maze;
  late Player player;
  late List<Ghost> ghosts;

  // ── Game state ───────────────────────────────
  GameState gameState = GameState.ready;
  int score = 0;
  int highScore = 0;
  int level = 1;

  // ── Ghost eat combo (for escalating points) ──
  int _ghostEatCombo = 0;

  // ── Game loop timer ──────────────────────────
  Timer? _ticker;
  static const Duration _tickInterval = Duration(milliseconds: 16); // ~60 fps

  // ── Power pellet flicker for ghosts ──────────
  bool get ghostFlicker {
    // Ghosts flicker when frightened time is running out (<60 ticks left).
    return ghosts.any(
        (g) => g.state == GhostState.frightened && g.frightenedTicksLeft < 60);
  }

  GameController() {
    _init();
  }

  // ── Initialisation ───────────────────────────

  void _init() {
    maze = Maze(cols: cols, rows: rows);
    player = Player(col: playerStartCol, row: playerStartRow);
    _spawnGhosts();
    gameState = GameState.ready;
  }

  void _spawnGhosts() {
    ghosts = [
      Ghost(
        personality: GhostPersonality.blinky,
        col: 9, row: 9,
        spawnCol: 9, spawnRow: 9,
        currentDir: Direction.left,
      ),
      Ghost(
        personality: GhostPersonality.pinky,
        col: 8, row: 10,
        spawnCol: 8, spawnRow: 10,
        currentDir: Direction.right,
      ),
      Ghost(
        personality: GhostPersonality.inky,
        col: 9, row: 10,
        spawnCol: 9, spawnRow: 10,
        currentDir: Direction.left,
      ),
      Ghost(
        personality: GhostPersonality.clyde,
        col: 10, row: 10,
        spawnCol: 10, spawnRow: 10,
        currentDir: Direction.right,
      ),
    ];
  }

  // ── Public controls ──────────────────────────

  void startGame() {
    gameState = GameState.playing;
    _startLoop();
    notifyListeners();
  }

  void pauseGame() {
    if (gameState != GameState.playing) return;
    gameState = GameState.paused;
    _ticker?.cancel();
    notifyListeners();
  }

  void resumeGame() {
    if (gameState != GameState.paused) return;
    gameState = GameState.playing;
    _startLoop();
    notifyListeners();
  }

  void restartGame() {
    _ticker?.cancel();
    score = 0;
    level = 1;
    _ghostEatCombo = 0;
    maze.reset();
    player.reset(playerStartCol, playerStartRow);
    player.lives = 3;
    _spawnGhosts();
    gameState = GameState.ready;
    notifyListeners();
  }

  /// Called by the UI when the player swipes or presses a key.
  void setDirection(Direction dir) {
    if (gameState != GameState.playing) return;
    player.nextDir = dir;
  }

  // ── Game loop ─────────────────────────────────

  void _startLoop() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _tick());
  }

  void _tick() {
    if (gameState != GameState.playing) return;

    // 1. Update player.
    player.update(maze);

    // 2. Collect pellets.
    _collectPellets();

    // 3. Update ghosts.
    final blinky = ghosts.firstWhere(
        (g) => g.personality == GhostPersonality.blinky,
        orElse: () => ghosts.first);
    for (final ghost in ghosts) {
      ghost.update(maze, player, blinky);
    }

    // 4. Collision detection.
    _checkGhostCollisions();

    // 5. Level complete?
    _checkLevelComplete();

    // Notify UI to repaint.
    notifyListeners();
  }

  void _collectPellets() {
    final tile = maze.collectTile(player.col, player.row);
    switch (tile) {
      case TileType.dot:
        score += 10;
        break;
      case TileType.powerPellet:
        score += 50;
        _ghostEatCombo = 0;
        for (final g in ghosts) {
          g.frighten();
        }
        break;
      default:
        break;
    }
  }

  void _checkGhostCollisions() {
    for (final ghost in ghosts) {
      // Use Manhattan distance for collision detection (tile-level).
      final dc = (ghost.renderCol - player.renderCol).abs();
      final dr = (ghost.renderRow - player.renderRow).abs();
      if (dc < 0.8 && dr < 0.8) {
        if (ghost.state == GhostState.frightened) {
          // Eat the ghost.
          ghost.eaten();
          _ghostEatCombo++;
          score += 200 * (1 << (_ghostEatCombo - 1)); // 200, 400, 800, 1600
        } else if (ghost.state == GhostState.normal) {
          // Pac-Man dies.
          _pacmanDied();
          return;
        }
      }
    }
  }

  void _pacmanDied() {
    player.lives--;
    if (player.lives <= 0) {
      if (score > highScore) highScore = score;
      gameState = GameState.gameOver;
      _ticker?.cancel();
    } else {
      // Reset positions but keep maze state.
      player.reset(playerStartCol, playerStartRow);
      _spawnGhosts();
    }
    notifyListeners();
  }

  void _checkLevelComplete() {
    // Count remaining dots.
    int remaining = 0;
    for (var row in maze.grid) {
      for (var tile in row) {
        if (tile == TileType.dot || tile == TileType.powerPellet) remaining++;
      }
    }
    if (remaining == 0) {
      level++;
      _ticker?.cancel();
      gameState = GameState.levelComplete;
      Future.delayed(const Duration(seconds: 2), _nextLevel);
    }
  }

  void _nextLevel() {
    maze.reset();
    player.reset(playerStartCol, playerStartRow);
    _spawnGhosts();
    gameState = GameState.playing;
    _startLoop();
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
