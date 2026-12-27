import 'dart:math' as math;
import 'package:flutter/material.dart';

class BlockPiece {
  final List<List<int>> cells; // 1 = filled, 0 = empty
  final Color color;

  const BlockPiece({required this.cells, required this.color});

  int get rows => cells.length;
  int get cols => cells[0].length;
  int get blockCount {
    int c = 0;
    for (final r in cells) {
      for (final v in r) {
        if (v == 1) c++;
      }
    }
    return c;
  }
}

class PlacementResult {
  final bool placed;
  final int linesCleared;
  final List<int> clearedRows;
  final List<int> clearedCols;
  final int pointsEarned;
  final int rawCoinsEarned;
  final int combo;
  final bool gameOver;

  const PlacementResult({
    required this.placed,
    this.linesCleared = 0,
    this.clearedRows = const [],
    this.clearedCols = const [],
    this.pointsEarned = 0,
    this.rawCoinsEarned = 0,
    this.combo = 0,
    this.gameOver = false,
  });
}

class BlockBlastLogic {
  static const int gridSize = 8;

  static const List<Color> _gemColors = [
    Color(0xFFEF4444), // Ruby
    Color(0xFF3B82F6), // Sapphire
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber Gold
    Color(0xFFA855F7), // Amethyst
    Color(0xFF06B6D4), // Turquoise
    Color(0xFFEC4899), // Rose Quartz
  ];

  static const List<List<List<int>>> _easyShapes = [
    [[1]],
    [[1, 1]],
    [[1], [1]],
    [[1, 1, 1]],
    [[1], [1], [1]],
    [[1, 1], [1, 1]],
    [[1, 0], [1, 1]],
    [[0, 1], [1, 1]],
  ];

  static const List<List<List<int>>> _mediumShapes = [
    [[1, 1, 1, 1]],
    [[1], [1], [1], [1]],
    [[1, 1, 1], [0, 1, 0]],
    [[1, 0, 0], [1, 1, 1]],
    [[0, 0, 1], [1, 1, 1]],
    [[1, 1, 0], [0, 1, 1]],
    [[0, 1, 1], [1, 1, 0]],
    [[1, 1], [1, 0], [1, 0]],
  ];

  static const List<List<List<int>>> _hardShapes = [
    [[1, 1, 1], [1, 1, 1]],
    [[1, 1], [1, 1], [1, 1]],
    [[1, 1, 1], [1, 1, 1], [1, 1, 1]],
    [[1, 1, 1, 1, 1]],
    [[1], [1], [1], [1], [1]],
  ];

  final math.Random _rng;
  late List<List<Color?>> grid;
  List<BlockPiece?> tray = [null, null, null];
  int score = 0;
  int rawCoinsEarned = 0;
  int totalLines = 0;
  int combo = 0;
  int maxCombo = 0;
  bool gameOver = false;

  BlockBlastLogic({int? seed}) : _rng = math.Random(seed) {
    reset();
  }

  void reset() {
    grid = List.generate(gridSize, (_) => List<Color?>.filled(gridSize, null));
    score = 0;
    rawCoinsEarned = 0;
    totalLines = 0;
    combo = 0;
    maxCombo = 0;
    gameOver = false;
    _refillTray();
  }

  bool canPlace(BlockPiece piece, int startRow, int startCol) {
    for (int r = 0; r < piece.rows; r++) {
      for (int c = 0; c < piece.cols; c++) {
        if (piece.cells[r][c] == 1) {
          final gr = startRow + r;
          final gc = startCol + c;
          if (gr < 0 || gr >= gridSize || gc < 0 || gc >= gridSize) {
            return false;
          }
          if (grid[gr][gc] != null) return false;
        }
      }
    }
    return true;
  }

  bool canPieceFitAnywhere(BlockPiece piece) {
    for (int r = 0; r <= gridSize - piece.rows; r++) {
      for (int c = 0; c <= gridSize - piece.cols; c++) {
        if (canPlace(piece, r, c)) return true;
      }
    }
    return false;
  }

  /// Returns (rowsToClear, colsToClear) if piece were placed at (startRow, startCol)
  (List<int>, List<int>) previewClearLines(
      BlockPiece piece, int startRow, int startCol) {
    if (!canPlace(piece, startRow, startCol)) return ([], []);
    final temp = List.generate(
      gridSize,
      (r) => List<bool>.generate(gridSize, (c) => grid[r][c] != null),
    );
    for (int r = 0; r < piece.rows; r++) {
      for (int c = 0; c < piece.cols; c++) {
        if (piece.cells[r][c] == 1) {
          temp[startRow + r][startCol + c] = true;
        }
      }
    }
    final rows = <int>[];
    final cols = <int>[];
    for (int r = 0; r < gridSize; r++) {
      if (temp[r].every((v) => v)) rows.add(r);
    }
    for (int c = 0; c < gridSize; c++) {
      bool full = true;
      for (int r = 0; r < gridSize; r++) {
        if (!temp[r][c]) {
          full = false;
          break;
        }
      }
      if (full) cols.add(c);
    }
    return (rows, cols);
  }

  PlacementResult placePiece(int trayIndex, int startRow, int startCol) {
    if (gameOver || trayIndex < 0 || trayIndex >= tray.length) {
      return const PlacementResult(placed: false);
    }
    final piece = tray[trayIndex];
    if (piece == null || !canPlace(piece, startRow, startCol)) {
      return const PlacementResult(placed: false);
    }

    // Place blocks
    for (int r = 0; r < piece.rows; r++) {
      for (int c = 0; c < piece.cols; c++) {
        if (piece.cells[r][c] == 1) {
          grid[startRow + r][startCol + c] = piece.color;
        }
      }
    }
    tray[trayIndex] = null;

    // Detect full rows and columns simultaneously
    final clearedRows = <int>[];
    final clearedCols = <int>[];
    for (int r = 0; r < gridSize; r++) {
      if (grid[r].every((cell) => cell != null)) clearedRows.add(r);
    }
    for (int c = 0; c < gridSize; c++) {
      bool full = true;
      for (int r = 0; r < gridSize; r++) {
        if (grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) clearedCols.add(c);
    }

    for (final r in clearedRows) {
      for (int c = 0; c < gridSize; c++) {
        grid[r][c] = null;
      }
    }
    for (final c in clearedCols) {
      for (int r = 0; r < gridSize; r++) {
        grid[r][c] = null;
      }
    }

    final lines = clearedRows.length + clearedCols.length;
    int points = piece.blockCount * 10;
    int coins = math.max(1, piece.blockCount ~/ 2);

    if (lines > 0) {
      combo++;
      if (combo > maxCombo) maxCombo = combo;
      totalLines += lines;
      final multiLineBonus = lines > 1 ? lines * 60 : 0;
      final comboBonus = combo * 45;
      points += lines * 120 + multiLineBonus + comboBonus;
      coins += lines * 18 + (lines > 1 ? lines * 12 : 0) + combo * 10;
    } else {
      combo = 0;
    }

    score += points;
    rawCoinsEarned += coins;

    // Refill tray when all 3 pieces are used
    if (tray.every((p) => p == null)) {
      _refillTray();
    }

    // Check game over: none of the remaining pieces fit anywhere
    gameOver = !_hasAnyValidMove();

    return PlacementResult(
      placed: true,
      linesCleared: lines,
      clearedRows: clearedRows,
      clearedCols: clearedCols,
      pointsEarned: points,
      rawCoinsEarned: coins,
      combo: combo,
      gameOver: gameOver,
    );
  }

  bool _hasAnyValidMove() {
    for (final p in tray) {
      if (p != null && canPieceFitAnywhere(p)) return true;
    }
    return false;
  }

  void _refillTray() {
    final pool = <List<List<int>>>[..._easyShapes, ..._mediumShapes];
    if (score >= 400) {
      pool.addAll(_hardShapes);
    }

    for (int i = 0; i < 3; i++) {
      final shape = pool[_rng.nextInt(pool.length)];
      final color = _gemColors[_rng.nextInt(_gemColors.length)];
      tray[i] = BlockPiece(cells: shape, color: color);
    }

    // Fairness guarantee: if none of the 3 random pieces fit, try swapping slot 0 to a fitting piece
    if (!_hasAnyValidMove()) {
      for (final shape in _easyShapes) {
        final candidate = BlockPiece(
          cells: shape,
          color: _gemColors[_rng.nextInt(_gemColors.length)],
        );
        if (canPieceFitAnywhere(candidate)) {
          tray[0] = candidate;
          break;
        }
      }
    }
  }
}
