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
              title: const Text('ساحات القتال والممالك',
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
                    height: 122,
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
                          Image.asset(k.arenaMapAsset, fit: BoxFit.cover),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerRight,
                                end: Alignment.centerLeft,
                                colors: [
                                  Colors.black.withValues(alpha: 0.86),
                                  Colors.black.withValues(alpha: 0.32),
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
                                        'الساحة ${k.id} — ${k.nameAr}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        k.subtitleAr,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        unlocked
                                            ? (selected
                                                ? 'الساحة النشطة حاليًا'
                                                : 'اضغط للقتال في هذه الساحة')
                                            : 'تُفتح عند ${k.requiredTrophies} كأس (لديك ${prog.trophies})',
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
                                          ? Icons.sports_martial_arts_rounded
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
