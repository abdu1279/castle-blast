import 'package:flutter/material.dart';
import '../models/castle_models.dart';
import '../services/storage_service.dart';

class KingdomsScreen extends StatelessWidget {
  const KingdomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (_, __) {
        final prog = StorageService.instance.progress;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFF0B1324),
            appBar: AppBar(
              backgroundColor: const Color(0xFF13203A),
              foregroundColor: Colors.white,
              title: const Text('الممالك والبيئات',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            body: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: kKingdoms.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final k = kKingdoms[i];
                final unlocked = prog.isKingdomUnlocked(k);
                final selected = prog.selectedKingdomId == k.id;

                return GestureDetector(
                  onTap: unlocked
                      ? () {
                          StorageService.instance.selectKingdom(k.id);
                          Navigator.of(context).pop();
                        }
                      : null,
                  child: Container(
                    height: 118,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFFBBF24)
                            : (unlocked ? k.accentColor : Colors.white12),
                        width: selected ? 2.6 : 1.3,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(k.bgAsset, fit: BoxFit.cover),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerRight,
                                end: Alignment.centerLeft,
                                colors: [
                                  Colors.black.withValues(alpha: 0.85),
                                  Colors.black.withValues(alpha: 0.35),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        k.nameAr,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        k.subtitleAr,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12.5),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        unlocked
                                            ? (selected
                                                ? 'المملكة النشطة حاليًا'
                                                : 'اضغط للانتقال إلى هذه المملكة')
                                            : 'تُفتح عند مستوى القلعة ${k.requiredCastleLevel} أو الموجة ${k.requiredWave}',
                                        style: TextStyle(
                                          color: selected
                                              ? const Color(0xFFFBBF24)
                                              : (unlocked
                                                  ? const Color(0xFF4ADE80)
                                                  : Colors.amberAccent),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : (unlocked
                                          ? Icons.castle_rounded
                                          : Icons.lock_rounded),
                                  color: selected
                                      ? const Color(0xFFFBBF24)
                                      : Colors.white70,
                                  size: 30,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
