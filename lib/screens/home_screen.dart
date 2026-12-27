import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/castle_painter.dart';
import 'battle_screen.dart';
import 'block_blast_screen.dart';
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
          title: const Text('مكافأة اليوم!',
              style: TextStyle(
                  color: Color(0xFFFBBF24), fontWeight: FontWeight.w900)),
          content: Text(
            'حصلت على +$reward عملة ذهبية و +5 جواهر!\nسلسلة الدخول: ${storage.progress.dailyStreak} يوم.',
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
                // 9:16 Kingdom Environment Backdrop
                Image.asset(kingdom.bgAsset, fit: BoxFit.cover),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Header: Castle Blast Logo + Coins + Settings
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                        child: Row(
                          children: [
                            // Castle Blast brand badge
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
                                      Shadow(
                                          color: Colors.black, blurRadius: 8),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${kingdom.nameAr} • مستوى القلعة ${prog.castleLevel}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11.5),
                                ),
                              ],
                            ),
                            const Spacer(),
                            // Daily reward icon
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

                      // Economy & Level Strip
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            _topPill(Icons.monetization_on, '${prog.coins}',
                                const Color(0xFFFBBF24)),
                            const SizedBox(width: 8),
                            _topPill(Icons.trending_up_rounded,
                                '×${prog.incomeMultiplier}', const Color(0xFF4ADE80)),
                            const SizedBox(width: 8),
                            _topPill(Icons.military_tech_rounded,
                                'Lv.${prog.playerLevel}', const Color(0xFF38BDF8)),
                          ],
                        ),
                      ),

                      // Visual Centerpiece: Animated Evolving Castle
                      Expanded(
                        child: Center(
                          child: SizedBox(
                            width: 310,
                            height: 270,
                            child: CustomPaint(
                              painter: CastlePainter(
                                castleLevel: prog.castleLevel,
                                kingdom: kingdom,
                                animTime: _animTime,
                                defenderCount: prog.defenderCount,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Primary Action Buttons (Block Blast + Castle Battle)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: _primaryCta(
                                title: 'لغز المكعبات',
                                subtitle: 'اكسب الذهب (×${prog.incomeMultiplier})',
                                icon: Icons.grid_view_rounded,
                                colors: const [
                                  Color(0xFF2563EB),
                                  Color(0xFF1D4ED8)
                                ],
                                onTap: () {
                                  SoundService.instance.playSfx('sfx_click.wav');
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const BlockBlastScreen()),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _primaryCta(
                                title: 'دافع عن القلعة',
                                subtitle: 'الموجة #${prog.currentWave}',
                                icon: Icons.shield_rounded,
                                colors: const [
                                  Color(0xFFDC2626),
                                  Color(0xFF991B1B)
                                ],
                                onTap: () {
                                  SoundService.instance.playSfx('sfx_click.wav');
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          BattleScreen(wave: prog.currentWave),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Bottom Navigation Bar: Upgrades, Characters, Kingdoms
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Row(
                          children: [
                            _navBtn(
                              label: 'تطوير القلعة',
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
                              label: 'الأبطال',
                              icon: Icons.style_rounded,
                              color: const Color(0xFFC084FC),
                              onTap: () {
                                SoundService.instance.playSfx('sfx_click.wav');
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const CharactersScreen()),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            _navBtn(
                              label: 'الممالك',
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
          color: Colors.black.withValues(alpha: 0.62),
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

  Widget _primaryCta({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFBBF24), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.45),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 4),
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900)),
            Text(subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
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
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
