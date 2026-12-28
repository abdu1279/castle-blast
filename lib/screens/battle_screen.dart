import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../game/arena_battle_engine.dart';
import '../models/castle_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/arena_renderer.dart';

class BattleScreen extends StatefulWidget {
  const BattleScreen({super.key});

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin {
  late ArenaBattleEngine _engine;
  late Ticker _ticker;
  Duration _last = Duration.zero;
  final GlobalKey _arenaKey = GlobalKey();

  int? _selectedHandIndex;
  Offset? _dragNormalizedPos;
  bool _resultRecorded = false;
  int _earnedGold = 0;
  int _trophyDelta = 0;
  BattleChest? _earnedChest;

  @override
  void initState() {
    super.initState();
    _engine = ArenaBattleEngine(StorageService.instance.progress);
    _engine.addListener(_onEngineUpdate);
    _ticker = createTicker(_onTick)..start();
  }

  void _onEngineUpdate() {
    if (_engine.battleEnded && !_resultRecorded) {
      _recordResult();
    }
    if (mounted) setState(() {});
  }

  Future<void> _recordResult() async {
    _resultRecorded = true;
    final (gold, delta, chest) = await StorageService.instance.recordBattleResult(
      victory: _engine.playerWon,
      playerCrowns: _engine.playerCrowns,
      enemyCrowns: _engine.enemyCrowns,
    );
    if (mounted) {
      setState(() {
        _earnedGold = gold;
        _trophyDelta = delta;
        _earnedChest = chest;
      });
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    _engine.update(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.removeListener(_onEngineUpdate);
    _engine.dispose();
    super.dispose();
  }

  Offset? _globalToArenaNormalized(Offset globalPos) {
    final box = _arenaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(globalPos);
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > box.size.width ||
        local.dy > box.size.height) {
      return null;
    }
    return Offset(local.dx / box.size.width, local.dy / box.size.height);
  }

  void _onArenaTapDown(TapDownDetails details) {
    if (_selectedHandIndex == null || _engine.battleEnded) return;
    final norm = _globalToArenaNormalized(details.globalPosition);
    if (norm == null) return;
    if (_engine.deployPlayerCard(_selectedHandIndex!, norm.dx, norm.dy)) {
      setState(() {
        _selectedHandIndex = null;
        _dragNormalizedPos = null;
      });
    }
  }

  String _formatTimer(double seconds) {
    final total = seconds.ceil().clamp(0, 999);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final kingdom = StorageService.instance.progress.currentKingdom;
    final selectedCard = (_selectedHandIndex != null &&
            _selectedHandIndex! < _engine.hand.length)
        ? _engine.cardById(_engine.hand[_selectedHandIndex!])
        : null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF090F1D),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                // Top Battle HUD (Timer, Crowns, Exit)
                SafeArea(
                  bottom: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0E172A),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFFBBF24), width: 1.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.flag_rounded,
                              color: Colors.white60, size: 22),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                        // Player Crowns
                        _crownBadge('أنت', _engine.playerCrowns,
                            const Color(0xFF38BDF8)),
                        const Spacer(),
                        // Timer + Double Elixir Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: _engine.isDoubleElixir()
                                ? const Color(0xFF7E22CE)
                                : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _engine.isDoubleElixir()
                                  ? const Color(0xFFE879F9)
                                  : Colors.white24,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _formatTimer(_engine.timeLeft),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                              if (_engine.isDoubleElixir()) ...[
                                const SizedBox(width: 5),
                                const Text('×2',
                                    style: TextStyle(
                                        color: Color(0xFFFDE047),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12)),
                              ],
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Enemy Crowns
                        _crownBadge('الخصم', _engine.enemyCrowns,
                            const Color(0xFFEF4444)),
                      ],
                    ),
                  ),
                ),

                // Center Real-Time 3D Fantasy Battle Arena
                Expanded(
                  child: GestureDetector(
                    onTapDown: _onArenaTapDown,
                    child: Stack(
                      key: _arenaKey,
                      fit: StackFit.expand,
                      children: [
                        Image.asset(kingdom.arenaMapAsset, fit: BoxFit.cover),
                        CustomPaint(
                          painter: ArenaRenderer(
                            engine: _engine,
                            selectedCard: selectedCard,
                            dragNormalizedPos: _dragNormalizedPos,
                          ),
                        ),

                        // Dynamic In-Battle Announcement Banner
                        if (_engine.announcementAr != null)
                          Positioned(
                            top: 14,
                            left: 24,
                            right: 24,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 7),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFFFBBF24),
                                      width: 1.5),
                                ),
                                child: Text(
                                  _engine.announcementAr!,
                                  style: const TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Bottom Battle Dock: 4-Card Hand + Next + Elixir Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0E172A),
                    border: Border(
                      top: BorderSide(color: Color(0xFFFBBF24), width: 2),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 4 Cards + Next preview
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ...List.generate(_engine.hand.length, (i) {
                              final card = _engine.cardById(_engine.hand[i]);
                              final canPlay =
                                  _engine.playerElixir >= card.elixirCost;
                              final isSel = _selectedHandIndex == i;
                              return Expanded(
                                child: Listener(
                                  onPointerDown: (_) {
                                    if (!canPlay) return;
                                    SoundService.instance
                                        .playSfx('sfx_click.wav', scale: 0.6);
                                    setState(() => _selectedHandIndex = i);
                                  },
                                  onPointerMove: (e) {
                                    if (_selectedHandIndex != i) return;
                                    setState(() {
                                      _dragNormalizedPos =
                                          _globalToArenaNormalized(e.position);
                                    });
                                  },
                                  onPointerUp: (e) {
                                    if (_selectedHandIndex != i) return;
                                    final norm =
                                        _globalToArenaNormalized(e.position);
                                    if (norm != null) {
                                      if (_engine.deployPlayerCard(
                                          i, norm.dx, norm.dy)) {
                                        _selectedHandIndex = null;
                                      }
                                    }
                                    setState(() => _dragNormalizedPos = null);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 120),
                                    height: isSel ? 94 : 84,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 3),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSel
                                            ? const Color(0xFFFDE047)
                                            : (canPlay
                                                ? card.rarityColor
                                                : Colors.white12),
                                        width: isSel ? 2.6 : 1.6,
                                      ),
                                      boxShadow: isSel
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFFFBBF24)
                                                    .withValues(alpha: 0.55),
                                                blurRadius: 10,
                                              )
                                            ]
                                          : null,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.asset(card.portraitAsset,
                                              fit: BoxFit.cover),
                                          if (!canPlay)
                                            Container(
                                                color: Colors.black
                                                    .withValues(alpha: 0.62)),
                                          // Elixir cost droplet
                                          Positioned(
                                            top: 3,
                                            right: 3,
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              alignment: Alignment.center,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF9333EA),
                                              ),
                                              child: Text(
                                                '${card.elixirCost}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ),
                                          // Card Arabic short name
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              color: Colors.black
                                                  .withValues(alpha: 0.72),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 2),
                                              child: Text(
                                                card.nameAr,
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                            // Next Card mini preview
                            Container(
                              width: 44,
                              height: 60,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      _engine
                                          .cardById(_engine.nextCardId)
                                          .portraitAsset,
                                      fit: BoxFit.cover,
                                    ),
                                    Container(
                                      color: Colors.black.withValues(alpha: 0.4),
                                      alignment: Alignment.bottomCenter,
                                      child: const Text(
                                        'التالي',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // Glowing Purple Elixir Bar (0..10)
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF9333EA),
                                borderRadius: BorderRadius.circular(8),
                                border:
                                    Border.all(color: const Color(0xFFE879F9)),
                              ),
                              child: Text(
                                '${_engine.playerElixir.floor()}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: (_engine.playerElixir /
                                          ArenaBattleEngine.maxElixir)
                                      .clamp(0.0, 1.0),
                                  minHeight: 16,
                                  backgroundColor: const Color(0xFF1E1B4B),
                                  valueColor: const AlwaysStoppedAnimation(
                                      Color(0xFFC026D3)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Victory / Defeat Results Overlay
            if (_engine.battleEnded) _buildResultModal(),
          ],
        ),
      ),
    );
  }

  Widget _crownBadge(String label, int crowns, Color color) {
    return Row(
      children: [
        Text(label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(width: 4),
        ...List.generate(
          3,
          (i) => Icon(
            Icons.workspace_premium_rounded,
            size: 16,
            color: i < crowns ? const Color(0xFFFBBF24) : Colors.white12,
          ),
        ),
      ],
    );
  }

  Widget _buildResultModal() {
    final won = _engine.playerWon;
    return Container(
      color: Colors.black.withValues(alpha: 0.82),
      alignment: Alignment.center,
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E293B), Color(0xFF0B1120)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: won ? const Color(0xFFFBBF24) : const Color(0xFFEF4444),
            width: 2.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Icon(
                  Icons.workspace_premium_rounded,
                  size: 46,
                  color: i < _engine.playerCrowns
                      ? const Color(0xFFFBBF24)
                      : Colors.white12,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              won ? 'نصر ملكي!' : 'هزيمة في المعركة',
              style: TextStyle(
                color: won ? const Color(0xFFFBBF24) : const Color(0xFFF87171),
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'النتيجة: ${_engine.playerCrowns} - ${_engine.enemyCrowns} تيجان',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _rewardPill(Icons.monetization_on, '+$_earnedGold',
                    const Color(0xFFFBBF24)),
                _rewardPill(
                  Icons.emoji_events_rounded,
                  _trophyDelta >= 0 ? '+$_trophyDelta' : '$_trophyDelta',
                  _trophyDelta >= 0
                      ? const Color(0xFF4ADE80)
                      : const Color(0xFFF87171),
                ),
              ],
            ),
            if (_earnedChest != null) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _earnedChest!.color.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _earnedChest!.color),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inventory_2_rounded, color: _earnedChest!.color),
                    const SizedBox(width: 8),
                    Text(
                      'حصلت على ${_earnedChest!.nameAr}!',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBBF24),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.castle_rounded),
                label: const Text('العودة إلى المملكة',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rewardPill(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w900, fontSize: 15)),
        ],
      ),
    );
  }
}
