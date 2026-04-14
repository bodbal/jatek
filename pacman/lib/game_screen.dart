// ui/game_screen.dart
// Root game widget: handles input (swipe + keyboard), layout, and overlays.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import './game_controller.dart';
import './player.dart';
import 'game_painter.dart';
import 'hud.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller;

  // Swipe gesture tracking.
  Offset? _swipeStart;
  static const double _swipeThreshold = 20.0;

  @override
  void initState() {
    super.initState();
    _controller = GameController();
    // Re-draw whenever the controller notifies.
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ── Input handling ───────────────────────────

  void _handleSwipeStart(DragStartDetails d) {
    _swipeStart = d.globalPosition;
  }

  void _handleSwipeUpdate(DragUpdateDetails d) {
    if (_swipeStart == null) return;
    final delta = d.globalPosition - _swipeStart!;
    if (delta.distance < _swipeThreshold) return;

    final dir = _deltaToDirection(delta);
    if (dir != null) {
      _controller.setDirection(dir);
      _swipeStart = d.globalPosition;
    }
  }

  void _handleSwipeEnd(DragEndDetails d) {
    _swipeStart = null;
  }

  Direction? _deltaToDirection(Offset delta) {
    if (delta.dx.abs() > delta.dy.abs()) {
      return delta.dx > 0 ? Direction.right : Direction.left;
    } else {
      return delta.dy > 0 ? Direction.down : Direction.up;
    }
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    Direction? dir;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
      case LogicalKeyboardKey.keyW:
        dir = Direction.up;
        break;
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.keyS:
        dir = Direction.down;
        break;
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.keyA:
        dir = Direction.left;
        break;
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.keyD:
        dir = Direction.right;
        break;
      case LogicalKeyboardKey.escape:
      case LogicalKeyboardKey.keyP:
        _togglePause();
        return;
      default:
        return;
    }
    if (dir != null) _controller.setDirection(dir);
  }

  void _togglePause() {
    if (_controller.gameState == GameState.playing) {
      _controller.pauseGame();
    } else if (_controller.gameState == GameState.paused) {
      _controller.resumeGame();
    }
  }

  // ── Build ─────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      onKeyEvent: _handleKey,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              // HUD at the top.
              ListenableBuilder(
                listenable: _controller,
                builder: (_, __) => HUD(controller: _controller),
              ),

              // Game canvas in the middle.
              Expanded(
                child: GestureDetector(
                  onPanStart: _handleSwipeStart,
                  onPanUpdate: _handleSwipeUpdate,
                  onPanEnd: _handleSwipeEnd,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Compute tile size so the maze fits the available space.
                      final tileW = constraints.maxWidth /
                          GameController.cols;
                      final tileH = constraints.maxHeight /
                          GameController.rows;
                      final tileSize = tileW < tileH ? tileW : tileH;

                      final mazeW = tileSize * GameController.cols;
                      final mazeH = tileSize * GameController.rows;

                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          // Game world.
                          SizedBox(
                            width: mazeW,
                            height: mazeH,
                            child: ListenableBuilder(
                              listenable: _controller,
                              builder: (_, __) => CustomPaint(
                                painter: GamePainter(
                                  controller: _controller,
                                  tileSize: tileSize,
                                ),
                              ),
                            ),
                          ),

                          // Overlays.
                          if (_controller.gameState == GameState.ready)
                            Positioned.fill(
                              child: ReadyOverlay(
                                onStart: _controller.startGame,
                              ),
                            ),
                          if (_controller.gameState == GameState.gameOver)
                            Positioned.fill(
                              child: GameOverOverlay(
                                score: _controller.score,
                                highScore: _controller.highScore,
                                onRestart: _controller.restartGame,
                              ),
                            ),
                          if (_controller.gameState == GameState.levelComplete)
                            Positioned.fill(
                              child: LevelCompleteOverlay(
                                  level: _controller.level),
                            ),
                          if (_controller.gameState == GameState.paused)
                            Positioned.fill(
                              child: PausedOverlay(
                                  onResume: _controller.resumeGame),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              // D-pad for mobile (optional but helpful on small screens).
              _buildDPad(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDPad() {
    const btnSize = 52.0;
    const iconColor = Color(0xFFFFFF00);
    buttonStyle(Color bg) => ElevatedButton.styleFrom(
          backgroundColor: bg,
          minimumSize: const Size(btnSize, btnSize),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
        );

    btn(IconData icon, Direction dir) => ElevatedButton(
          style: buttonStyle(const Color(0xFF333333)),
          onPressed: () {
            if (_controller.gameState == GameState.ready) {
              _controller.startGame();
            }
            _controller.setDirection(dir);
          },
          child: Icon(icon, color: iconColor, size: 24),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pause row.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                style: buttonStyle(const Color(0xFF222222)),
                onPressed: _togglePause,
                child: const Icon(Icons.pause, color: Colors.white, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // D-pad.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              btn(Icons.arrow_left_rounded, Direction.left),
              Column(
                children: [
                  btn(Icons.arrow_drop_up_rounded, Direction.up),
                  btn(Icons.arrow_drop_down_rounded, Direction.down),
                ],
              ),
              btn(Icons.arrow_right_rounded, Direction.right),
            ],
          ),
        ],
      ),
    );
  }
}
