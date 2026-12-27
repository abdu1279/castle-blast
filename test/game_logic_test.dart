import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:castle_blast/game/block_blast_logic.dart';
import 'package:castle_blast/models/castle_models.dart';

void main() {
  group('BlockBlastLogic', () {
    test('places pieces accurately and rejects overlapping placements', () {
      final logic = BlockBlastLogic(seed: 42);
      const p = BlockPiece(
        cells: [
          [1, 1],
          [1, 1],
        ],
        color: Colors.red,
      );
      logic.tray[0] = p;
      expect(logic.canPlace(p, 0, 0), isTrue);
      final res = logic.placePiece(0, 0, 0);
      expect(res.placed, isTrue);
      expect(logic.grid[0][0], Colors.red);
      expect(logic.grid[1][1], Colors.red);
      expect(logic.canPlace(p, 0, 0), isFalse);
      expect(logic.canPlace(p, 7, 7), isFalse); // out of bounds
    });

    test('clears completed rows and columns simultaneously and increments combo', () {
      final logic = BlockBlastLogic(seed: 1);
      // Fill row 0 except col 7, and col 7 except row 0
      for (int c = 0; c < 7; c++) {
        logic.grid[0][c] = Colors.blue;
      }
      for (int r = 1; r < 8; r++) {
        logic.grid[r][7] = Colors.green;
      }
      logic.tray[0] = const BlockPiece(cells: [[1]], color: Colors.amber);
      final res = logic.placePiece(0, 0, 7);
      expect(res.placed, isTrue);
      expect(res.linesCleared, 2);
      expect(res.clearedRows, [0]);
      expect(res.clearedCols, [7]);
      expect(res.combo, 1);
      expect(logic.grid[0][0], isNull);
      expect(logic.grid[7][7], isNull);
    });

    test('detects game over when no remaining tray piece can fit', () {
      final logic = BlockBlastLogic(seed: 7);
      // Checkerboard pattern: no row or column is full, and no 2x2 piece can fit
      for (int r = 0; r < 8; r++) {
        for (int c = 0; c < 8; c++) {
          logic.grid[r][c] = ((r + c) % 2 == 0) ? Colors.grey : null;
        }
      }
      logic.tray = [
        const BlockPiece(cells: [[1, 1], [1, 1]], color: Colors.red),
        const BlockPiece(cells: [[1, 1], [1, 1]], color: Colors.blue),
        const BlockPiece(cells: [[1]], color: Colors.green),
      ];
      final res = logic.placePiece(2, 0, 1); // valid 1x1 placement, doesn't clear any line
      expect(res.placed, isTrue);
      expect(res.gameOver, isTrue);
    });
  });

  group('Castle Economy & Save Serialization', () {
    test('JSON round-trip preserves coins, upgrades, multipliers, and cards', () {
      const original = PlayerProgress(
        coins: 4520,
        gems: 35,
        bestPuzzleScore: 3120,
        currentWave: 7,
        highestWaveCleared: 6,
        selectedKingdomId: 2,
        multiplierTier: 3,
        upgradeLevels: {'wall_hp': 6, 'archer_dmg': 5},
        cardLevels: {'royal_archer': 3, 'fire_mage': 2},
      );
      final decoded = PlayerProgress.decode(original.encode());
      expect(decoded.coins, 4520);
      expect(decoded.incomeMultiplier, 3.0);
      expect(decoded.castleLevel, original.castleLevel);
      expect(decoded.getUpgradeLevel('wall_hp'), 6);
      expect(decoded.getCardLevel('fire_mage'), 2);
      expect(decoded.selectedKingdomId, 2);
    });
  });
}
