import 'package:flutter/material.dart';
import '../models/castle_models.dart';
import '../services/storage_service.dart';

class CharactersScreen extends StatelessWidget {
  const CharactersScreen({super.key});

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
              title: const Text('بطاقات الأبطال',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on,
                          color: Color(0xFFFBBF24), size: 18),
                      const SizedBox(width: 4),
                      Text('${prog.coins}',
                          style: const TextStyle(
                              color: Color(0xFFFBBF24),
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
            body: GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.64,
              ),
              itemCount: kHeroCards.length,
              itemBuilder: (_, i) {
                final card = kHeroCards[i];
                final lvl = prog.getCardLevel(card.id);
                final unlocked = lvl > 0;
                final cost = unlocked ? card.upgradeCost(lvl) : card.unlockCost;
                final canAfford = prog.coins >= cost;

                return Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF15223B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: unlocked
                          ? card.rarityColor
                          : card.rarityColor.withValues(alpha: 0.35),
                      width: unlocked ? 2.2 : 1.2,
                    ),
                    boxShadow: unlocked
                        ? [
                            BoxShadow(
                              color: card.rarityColor.withValues(alpha: 0.25),
                              blurRadius: 12,
                            )
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Portrait / Emblem Banner
                      Expanded(
                        flex: 5,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(14)),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (card.portraitAsset != null)
                                Image.asset(card.portraitAsset!,
                                    fit: BoxFit.cover)
                              else
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        card.primaryColor,
                                        const Color(0xFF0B1324),
                                      ],
                                    ),
                                  ),
                                  child: Icon(card.emblem,
                                      size: 58, color: card.rarityColor),
                                ),
                              if (!unlocked)
                                Container(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.lock_rounded,
                                      color: Colors.white70, size: 32),
                                ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: card.rarityColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    card.rarityAr,
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                              if (unlocked)
                                Positioned(
                                  top: 6,
                                  left: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Lv.$lvl',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Card Stats & Action
                      Expanded(
                        flex: 6,
                        child: Padding(
                          padding: const EdgeInsets.all(9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.nameAr,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                card.roleAr,
                                style: TextStyle(
                                    color: card.rarityColor, fontSize: 10.5),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  const Icon(Icons.flash_on,
                                      color: Color(0xFFF87171), size: 13),
                                  Text(
                                    ' ${card.atkAt(unlocked ? lvl : 1)}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 10),
                                  const Icon(Icons.shield,
                                      color: Color(0xFF4ADE80), size: 13),
                                  Text(
                                    ' ${card.defAt(unlocked ? lvl : 1)}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: Text(
                                  card.abilityAr,
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 10),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(
                                width: double.infinity,
                                height: 34,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: canAfford
                                        ? (unlocked
                                            ? const Color(0xFF22C55E)
                                            : const Color(0xFFFBBF24))
                                        : const Color(0xFF283548),
                                    foregroundColor: canAfford
                                        ? Colors.black
                                        : Colors.white54,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  onPressed: canAfford
                                      ? () => StorageService.instance
                                          .unlockOrUpgradeCard(card)
                                      : null,
                                  child: Text(
                                    unlocked
                                        ? 'ترقية ($cost)'
                                        : 'فتح ($cost)',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
