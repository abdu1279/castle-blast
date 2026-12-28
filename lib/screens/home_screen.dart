import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/castle_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/castle_painter.dart';
import 'battle_screen.dart';
import 'characters_screen.dart';
import 'kingdoms_screen.dart';
import 'upgrades_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  double _animTime = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _animTime = elapsed.inMicroseconds / 1000000.0);
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _openChest(BattleChest chest) async {
    final res = await StorageService.instance.openChest(chest.id);
    if (res == null || !mounted) return;
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF111C33),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: chest.color, width: 2),
          ),
          title: Row(
            children: [
              Icon(Icons.inventory_2_rounded, color: chest.color, size: 28),
              const SizedBox(width: 8),
              Text('فتح ${chest.nameAr}!',
                  style: TextStyle(
                      color: chest.color, fontWeight: FontWeight.w900)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الذهب: +${res.gold}',
                  style: const TextStyle(
                      color: Color(0xFFFBBF24),
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              Text('الجواهر: +${res.gems}',
                  style: const TextStyle(
                      color: Color(0xFF38BDF8),
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
              const Divider(color: Colors.white12, height: 18),
              const Text('البطاقات المكتسبة:',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              ...res.cardsAwarded.entries.map((e) {
                final card = kBattleCards.firstWhere((c) => c.id == e.key,
                    orElse: () => kBattleCards.first);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(card.portraitAsset,
                            width: 30, height: 30, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(card.nameAr,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                      Text('×${e.value}',
                          style: TextStyle(
                              color: card.rarityColor,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                );
              }),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFBBF24),
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('استلام',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDailyRewardDialog() async {
    final storage = StorageService.instance;
    if (!storage.canClaimDailyReward) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لقد استلمت مكافأتك اليومية بالفعل! عد غدًا.'),
          backgroundColor: Color(0xFF1E293B),
        ),
      );
      return;
    }
    final reward = await storage.claimDailyReward();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF111C33),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFFBBF24), width: 1.8),
          ),
          title: const Text('مكافأة الملك اليومية!',
              style: TextStyle(
                  color: Color(0xFFFBBF24), fontWeight: FontWeight.w900)),
          content: Text(
            'حصلت على +$reward ذهب و +8 جواهر!\nسلسلة الدخول: ${storage.progress.dailyStreak} يوم.',
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('رائع!',
                  style: TextStyle(
                      color: Color(0xFF4ADE80), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAudioDialog() {
    showDialog(
      context: context,
      builder: (_) => AnimatedBuilder(
        animation: StorageService.instance,
        builder: (_, __) {
          final p = StorageService.instance.progress;
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF111C33),
              title: const Text('إعدادات الصوت',
                  style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text('المؤثرات',
                          style: TextStyle(color: Colors.white70)),
                      Expanded(
                        child: Slider(
                          value: p.sfxVolume,
                          activeColor: const Color(0xFFFBBF24),
                          onChanged: (v) =>
                              StorageService.instance.updateAudio(sfx: v),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Text('الموسيقى',
                          style: TextStyle(color: Colors.white70)),
                      Expanded(
                        child: Slider(
                          value: p.musicVolume,
                          activeColor: const Color(0xFFFBBF24),
                          onChanged: (v) =>
                              StorageService.instance.updateAudio(music: v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إغلاق',
                      style: TextStyle(color: Color(0xFFFBBF24))),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (_, __) {
        final prog = StorageService.instance.progress;
        final kingdom = prog.currentKingdom;
        final canDaily = StorageService.instance.canClaimDailyReward;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFF0A1120),
            body: Stack(
              fit: StackFit.expand,
              children: [
                // 9:16 3D Kingdom Backdrop
                Image.asset(kingdom.bgAsset, fit: BoxFit.cover),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.68),
                        Colors.black.withValues(alpha: 0.14),
                        Colors.black.withValues(alpha: 0.90),
                      ],
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Header: Castle Blast + Trophies + Daily Gift + Audio
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                        child: Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Castle Blast',
                                  style: TextStyle(
                                    color: Color(0xFFFBBF24),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    shadows: [
                                      Shadow(color: Colors.black, blurRadius: 8),
                                    ],
                                  ),
                                ),
                                Text(
                                  'الساحة ${kingdom.id}: ${kingdom.nameAr} • قلعة Lv.${prog.castleLevel}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11.5),
                                ),
                              ],
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _showDailyRewardDialog,
                              icon: Badge(
                                isLabelVisible: canDaily,
                                backgroundColor: const Color(0xFFEF4444),
                                child: const Icon(Icons.card_giftcard_rounded,
                                    color: Color(0xFFFBBF24), size: 26),
                              ),
                            ),
                            IconButton(
                              onPressed: _showAudioDialog,
                              icon: const Icon(Icons.volume_up_rounded,
                                  color: Colors.white, size: 24),
                            ),
                          ],
                        ),
                      ),

                      // Gold, Trophies, Gems Strip
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            _topPill(Icons.monetization_on, '${prog.gold}',
                                const Color(0xFFFBBF24)),
                            const SizedBox(width: 8),
                            _topPill(Icons.emoji_events_rounded,
                                '${prog.trophies}', const Color(0xFF4ADE80)),
                            const SizedBox(width: 8),
                            _topPill(Icons.diamond_rounded, '${prog.gems}',
                                const Color(0xFF38BDF8)),
                          ],
                        ),
                      ),

                      // Animated Castle Centerpiece
                      Expanded(
                        child: Center(
                          child: SizedBox(
                            width: 280,
                            height: 230,
                            child: CustomPaint(
                              painter: CastlePainter(
                                castleLevel: prog.castleLevel,
                                kingdom: kingdom,
                                animTime: _animTime,
                                defenderCount: prog.activeDeck.length.clamp(2, 6),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 4 Battle Chest Slots
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: List.generate(4, (i) {
                            final chest =
                                i < prog.chests.length ? prog.chests[i] : null;
                            return Expanded(
                              child: GestureDetector(
                                onTap:
                                    chest != null ? () => _openChest(chest) : null,
                                child: Container(
                                  height: 64,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: chest != null
                                        ? chest.color.withValues(alpha: 0.25)
                                        : Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: chest != null
                                          ? chest.color
                                          : Colors.white12,
                                      width: chest != null ? 1.8 : 1,
                                    ),
                                  ),
                                  child: chest != null
                                      ? Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.inventory_2_rounded,
                                                color: chest.color, size: 24),
                                            Text(
                                              'افتح الآن',
                                              style: TextStyle(
                                                color: chest.color,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ],
                                        )
                                      : const Center(
                                          child: Text(
                                            'صندوق فارغ',
                                            style: TextStyle(
                                                color: Colors.white30,
                                                fontSize: 10),
                                          ),
                                        ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Primary Heroic BATTLE Button
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: GestureDetector(
                          onTap: () {
                            SoundService.instance.playSfx('sfx_click.wav');
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const BattleScreen()),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                  color: const Color(0xFFFEF08A), width: 2.2),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.5),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.sports_martial_arts_rounded,
                                    color: Colors.black, size: 30),
                                SizedBox(width: 10),
                                Text(
                                  'معركة الساحة الآن!',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Bottom Nav: Deck & Cards, Upgrades, Arenas
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: Row(
                          children: [
                            _navBtn(
                              label: 'التشكيلة والأبطال',
                              icon: Icons.style_rounded,
                              color: const Color(0xFFC084FC),
                              onTap: () {
                                SoundService.instance.playSfx('sfx_click.wav');
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const CharactersScreen()),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            _navBtn(
                              label: 'تطوير المملكة',
                              icon: Icons.upgrade_rounded,
                              color: const Color(0xFFFBBF24),
                              onTap: () {
                                SoundService.instance.playSfx('sfx_click.wav');
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const UpgradesScreen()),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            _navBtn(
                              label: 'الساحات',
                              icon: Icons.public_rounded,
                              color: const Color(0xFF34D399),
                              onTap: () {
                                SoundService.instance.playSfx('sfx_click.wav');
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const KingdomsScreen()),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _topPill(IconData icon, String text, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 5),
            Text(text,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w900, fontSize: 13.5)),
          ],
        ),
      ),
    );
  }

  Widget _navBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFF111C33).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(height: 3),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
