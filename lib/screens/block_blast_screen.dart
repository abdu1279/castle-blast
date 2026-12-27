import 'package:flutter/material.dart';
import '../game/block_blast_logic.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';

class BlockBlastScreen extends StatefulWidget {
  const BlockBlastScreen({super.key});

  @override
  State<BlockBlastScreen> createState() => _BlockBlastScreenState();
}

class _BlockBlastScreenState extends State<BlockBlastScreen> {
  final BlockBlastLogic _logic = BlockBlastLogic();
  final GlobalKey _boardKey = GlobalKey();

  int? _draggingIndex;
  Offset? _dragGlobalPos;
  int? _hoverRow;
  int? _hoverCol;
  List<int> _previewRows = [];
  List<int> _previewCols = [];

  String? _comboBanner;
  bool _rewardClaimed = false;

  static const double _fingerLiftPx = 78.0;

  void _onDragStart(int index, Offset globalPos) {
    if (_logic.tray[index] == null || _logic.gameOver) return;
    SoundService.instance.playSfx('sfx_click.wav', scale: 0.7);
    setState(() {
      _draggingIndex = index;
      _dragGlobalPos = globalPos;
    });
    _updateHoverCell(globalPos);
  }

  void _onDragMove(Offset globalPos) {
    if (_draggingIndex == null) return;
    setState(() => _dragGlobalPos = globalPos);
    _updateHoverCell(globalPos);
  }

  void _updateHoverCell(Offset globalPos) {
    final idx = _draggingIndex;
    if (idx == null) return;
    final piece = _logic.tray[idx];
    if (piece == null) return;

    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(globalPos - const Offset(0, _fingerLiftPx));
    final boardSize = box.size.width;
    final cell = boardSize / BlockBlastLogic.gridSize;

    // Center the piece around the lifted touch point
    final col = ((local.dx / cell) - (piece.cols / 2.0)).round();
    final row = ((local.dy / cell) - (piece.rows / 2.0)).round();

    if (_logic.canPlace(piece, row, col)) {
      final (pRows, pCols) = _logic.previewClearLines(piece, row, col);
      setState(() {
        _hoverRow = row;
        _hoverCol = col;
        _previewRows = pRows;
        _previewCols = pCols;
      });
    } else {
      setState(() {
        _hoverRow = null;
        _hoverCol = null;
        _previewRows = [];
        _previewCols = [];
      });
    }
  }

  void _onDragEnd() {
    final idx = _draggingIndex;
    final r = _hoverRow;
    final c = _hoverCol;
    setState(() {
      _draggingIndex = null;
      _dragGlobalPos = null;
      _hoverRow = null;
      _hoverCol = null;
      _previewRows = [];
      _previewCols = [];
    });

    if (idx != null && r != null && c != null) {
      final res = _logic.placePiece(idx, r, c);
      if (res.placed) {
        if (res.linesCleared > 0) {
          SoundService.instance.playSfx(
              res.combo >= 2 ? 'sfx_combo.wav' : 'sfx_clear.wav');
          setState(() {
            _comboBanner = res.combo >= 2
                ? 'كومبو ×${res.combo}! (+${res.pointsEarned})'
                : (res.linesCleared > 1
                    ? 'انفجار ×${res.linesCleared}! (+${res.pointsEarned})'
                    : 'صف مكتمل! (+${res.pointsEarned})');
          });
          Future.delayed(const Duration(milliseconds: 1100), () {
            if (mounted) setState(() => _comboBanner = null);
          });
        } else {
          SoundService.instance.playSfx('sfx_place.wav');
        }
        setState(() {});
        if (res.gameOver) {
          _finishAndAward();
        }
      }
    }
  }

  Future<void> _finishAndAward() async {
    if (_rewardClaimed) return;
    _rewardClaimed = true;
    if (_logic.rawCoinsEarned > 0 || _logic.score > 0) {
      await StorageService.instance.awardPuzzleCoins(
        rawCoins: _logic.rawCoinsEarned,
        score: _logic.score,
        linesCleared: _logic.totalLines,
      );
      SoundService.instance.playSfx('sfx_coin.wav');
    }
    if (mounted) setState(() {});
  }

  void _restartGame() {
    SoundService.instance.playSfx('sfx_click.wav');
    setState(() {
      _logic.reset();
      _rewardClaimed = false;
      _comboBanner = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = StorageService.instance.progress;
    final mult = progress.incomeMultiplier;
    final projectedCoins = (_logic.rawCoinsEarned * mult).round();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E172A),
        body: Stack(
          children: [
            // Background gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF172554), Color(0xFF0B1120)],
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Top Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white),
                          onPressed: () async {
                            await _finishAndAward();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                        ),
                        const Expanded(
                          child: Text(
                            'Castle Blast — لغز المكعبات',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFFBBF24),
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded,
                              color: Colors.white70),
                          onPressed: () async {
                            await _finishAndAward();
                            _restartGame();
                          },
                        ),
                      ],
                    ),
                  ),

                  // Score / Best / Coins HUD
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _statChip('النقاط', '${_logic.score}',
                            const Color(0xFF38BDF8), Icons.stars_rounded),
                        const SizedBox(width: 8),
                        _statChip(
                            'الأفضل',
                            '${progress.bestPuzzleScore > _logic.score ? progress.bestPuzzleScore : _logic.score}',
                            const Color(0xFFC084FC),
                            Icons.emoji_events_rounded),
                        const SizedBox(width: 8),
                        _statChip('الذهب (×$mult)', '+$projectedCoins',
                            const Color(0xFFFBBF24), Icons.monetization_on),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Combo Banner Slot
                  SizedBox(
                    height: 28,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _comboBanner != null
                          ? Container(
                              key: ValueKey(_comboBanner),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _comboBanner!,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // 8x8 Medieval Stone Grid
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        key: _boardKey,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFF59E0B), width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.55),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: _buildBoardGrid(),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Bottom 3-Piece Tray
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
                    child: Row(
                      children: List.generate(3, (i) {
                        final piece = _logic.tray[i];
                        final isDragging = _draggingIndex == i;
                        return Expanded(
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) => _onDragStart(i, e.position),
                            onPointerMove: (e) => _onDragMove(e.position),
                            onPointerUp: (_) => _onDragEnd(),
                            onPointerCancel: (_) => _onDragEnd(),
                            child: Container(
                              height: 108,
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF162036),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: piece != null
                                      ? Colors.white24
                                      : Colors.white10,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: piece == null || isDragging
                                  ? const SizedBox.shrink()
                                  : _PieceWidget(piece: piece, cellSize: 17),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            // Floating Dragged Piece (lifted above finger!)
            if (_draggingIndex != null &&
                _dragGlobalPos != null &&
                _logic.tray[_draggingIndex!] != null)
              Builder(builder: (_) {
                final piece = _logic.tray[_draggingIndex!]!;
                final box =
                    _boardKey.currentContext?.findRenderObject() as RenderBox?;
                final cell = box != null
                    ? (box.size.width - 12) / BlockBlastLogic.gridSize
                    : 36.0;
                final w = piece.cols * cell;
                final h = piece.rows * cell;
                return Positioned(
                  left: _dragGlobalPos!.dx - w / 2,
                  top: _dragGlobalPos!.dy - _fingerLiftPx - h / 2,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.92,
                      child: _PieceWidget(piece: piece, cellSize: cell),
                    ),
                  ),
                );
              }),

            // Game Over Summary Modal
            if (_logic.gameOver)
              Container(
                color: Colors.black.withValues(alpha: 0.8),
                alignment: Alignment.center,
                child: Container(
                  width: 310,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111C33),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: const Color(0xFFFBBF24), width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.workspace_premium_rounded,
                          color: Color(0xFFFBBF24), size: 52),
                      const SizedBox(height: 8),
                      const Text(
                        'انتهت الجولة!',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      Text('النقاط: ${_logic.score}',
                          style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      Text('الصفوف المكتملة: ${_logic.totalLines}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'ربحت +$projectedCoins عملة ذهبية (×$mult)',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF22C55E),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _restartGame,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('العب مجددًا',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white30),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.castle_rounded),
                          label: const Text('العودة إلى القلعة'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoardGrid() {
    final dragged =
        _draggingIndex != null ? _logic.tray[_draggingIndex!] : null;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: List.generate(BlockBlastLogic.gridSize, (r) {
          return Expanded(
            child: Row(
              children: List.generate(BlockBlastLogic.gridSize, (c) {
                final existing = _logic.grid[r][c];
                bool isGhost = false;
                if (dragged != null && _hoverRow != null && _hoverCol != null) {
                  final pr = r - _hoverRow!;
                  final pc = c - _hoverCol!;
                  if (pr >= 0 &&
                      pr < dragged.rows &&
                      pc >= 0 &&
                      pc < dragged.cols &&
                      dragged.cells[pr][pc] == 1) {
                    isGhost = true;
                  }
                }
                final willClear =
                    _previewRows.contains(r) || _previewCols.contains(c);

                Color cellColor = const Color(0xFF0F172A);
                if (existing != null) {
                  cellColor = existing;
                } else if (isGhost && dragged != null) {
                  cellColor = dragged.color.withValues(alpha: 0.55);
                }

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: cellColor,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: willClear
                            ? const Color(0xFFFDE047)
                            : (existing != null
                                ? Colors.white38
                                : Colors.white10),
                        width: willClear ? 2.2 : 1,
                      ),
                      gradient: existing != null
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(existing, Colors.white, 0.28)!,
                                existing,
                                Color.lerp(existing, Colors.black, 0.25)!,
                              ],
                            )
                          : null,
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _statChip(String label, String val, Color c, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF152036),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: c, size: 17),
            const SizedBox(width: 5),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 10),
                      overflow: TextOverflow.ellipsis),
                  Text(val,
                      style: TextStyle(
                          color: c, fontSize: 13.5, fontWeight: FontWeight.w900),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PieceWidget extends StatelessWidget {
  final BlockPiece piece;
  final double cellSize;

  const _PieceWidget({required this.piece, required this.cellSize});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(piece.rows, (r) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(piece.cols, (c) {
              final filled = piece.cells[r][c] == 1;
              return Container(
                width: cellSize,
                height: cellSize,
                margin: const EdgeInsets.all(1.5),
                decoration: filled
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(piece.color, Colors.white, 0.3)!,
                            piece.color,
                            Color.lerp(piece.color, Colors.black, 0.25)!,
                          ],
                        ),
                        border: Border.all(color: Colors.white54, width: 1),
                      )
                    : null,
              );
            }),
          );
        }),
      ),
    );
  }
}
