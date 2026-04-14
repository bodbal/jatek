// models/maze.dart
// Defines the maze layout, tile types, and maze data structure.

/// Represents the type of each tile in the maze grid.
enum TileType {
  wall,       // Impassable wall
  dot,        // Regular pellet (10 pts)
  powerPellet,// Power pellet (50 pts) — lets Pac-Man eat ghosts
  empty,      // Already-collected or open corridor
  ghostHouse, // Ghost spawn area (ghosts can pass, Pac-Man cannot enter)
}

/// Encapsulates the full maze layout and provides helper queries.
class Maze {
  final int cols;
  final int rows;

  // 2-D grid of tile types, row-major order: grid[row][col]
  late List<List<TileType>> grid;

  // Total pellets at the start of the level (used to detect level clear)
  int totalDots = 0;

  Maze({required this.cols, required this.rows}) {
    _buildMaze();
  }

  // ─────────────────────────────────────────────
  //  Classic 19 × 21 Pac-Man-inspired layout
  //  Legend:  1=wall  0=dot  P=powerPellet  G=ghostHouse  E=empty
  // ─────────────────────────────────────────────
  static const List<String> _layout = [
    '1111111111111111111', // 0
    '1000000010000000001', // 1  (note: corners have dots)
    '1011011010110110101', // 2  walls create corridors
    '1P11011010110110P01', // 3  power pellets
    '1011011010110110101', // 4
    '1000000000000000001', // 5
    '1011010111011010101', // 6 (note: adjusted to avoid overly complex patterns)
    '1011010000010110101', // 7 (adjusted for proper corridors)
    '1011010111011010101', // 8
    '1000010GGGGG010000 1',// 9 ghost house row — will be handled specially
    '1111010G E G010111101',//10 — handled specially
    '1000010GGGGG010000 1',//11 ghost house row
    '1011010111011010101',//12
    '1011010000010110101',//13
    '1011010111011010101',//14
    '1000000000000000001',//15
    '1011011010110110101',//16
    '1P11011010110110P01',//17 power pellets
    '1011011010110110101',//18
    '1000000010000000001',//19
    '1111111111111111111',//20
  ];

  // Build the grid from the compact layout above.
  void _buildMaze() {
    // Use a hand-crafted, symmetric maze that is guaranteed playable.
    // W=wall, D=dot, P=power, G=ghostHouse, E=empty
    const W = TileType.wall;
    const D = TileType.dot;
    const P = TileType.powerPellet;
    const G = TileType.ghostHouse;
    const E = TileType.empty;

    grid = [
      [W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W], // 0
      [W,D,D,D,D,D,D,D,D,W,D,D,D,D,D,D,D,D,W], // 1
      [W,D,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,D,W], // 2
      [W,P,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,P,W], // 3
      [W,D,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,D,W], // 4
      [W,D,D,D,D,D,D,D,D,D,D,D,D,D,D,D,D,D,W], // 5
      [W,D,W,W,D,W,D,W,W,W,W,W,D,W,D,W,W,D,W], // 6
      [W,D,W,W,D,W,D,D,D,D,D,D,D,W,D,W,W,D,W], // 7
      [W,D,W,W,D,W,D,W,W,G,W,W,D,W,D,W,W,D,W], // 8
      [W,D,D,D,D,W,D,W,G,G,G,W,D,W,D,D,D,D,W], // 9
      [W,W,W,W,D,W,D,W,G,E,G,W,D,W,D,W,W,W,W], //10
      [E,E,E,W,D,W,D,W,G,G,G,W,D,W,D,W,E,E,E], //11 (tunnel exits)
      [W,W,W,W,D,W,D,W,W,W,W,W,D,W,D,W,W,W,W], //12
      [W,D,D,D,D,W,D,D,D,D,D,D,D,W,D,D,D,D,W], //13
      [W,D,W,W,D,W,D,W,W,W,W,W,D,W,D,W,W,D,W], //14
      [W,D,D,D,D,D,D,D,D,W,D,D,D,D,D,D,D,D,W], //15
      [W,D,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,D,W], //16
      [W,P,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,P,W], //17
      [W,D,W,W,D,W,W,D,W,W,W,D,W,W,D,W,W,D,W], //18
      [W,D,D,D,D,D,D,D,D,W,D,D,D,D,D,D,D,D,W], //19
      [W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W,W], //20
    ];

    // Count dots for win condition
    totalDots = 0;
    for (var row in grid) {
      for (var tile in row) {
        if (tile == D || tile == P) totalDots++;
      }
    }
  }

  /// Returns true if the given grid position is passable by Pac-Man.
  bool isPassable(int col, int row) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) return false;
    final t = grid[row][col];
    return t != TileType.wall && t != TileType.ghostHouse;
  }

  /// Returns true if the given position is passable by a ghost.
  bool isPassableForGhost(int col, int row) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) return false;
    return grid[row][col] != TileType.wall;
  }

  /// Collect the tile at [col, row]; returns the tile type that was there.
  TileType collectTile(int col, int row) {
    final t = grid[row][col];
    if (t == TileType.dot || t == TileType.powerPellet) {
      grid[row][col] = TileType.empty;
    }
    return t;
  }

  /// Reset the maze to its original state.
  void reset() => _buildMaze();
}
