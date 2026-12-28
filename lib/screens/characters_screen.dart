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
            backgroundColor: const Color(0xFF0A1120),
            appBar: AppBar(
              backgroundColor: const Color(0xFF13203A),
              foregroundColor: Colors.white,
              title: const Text('التشكيلة وبطاقات الجيش',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on,
                          color: Color(0xFFFBBF24), size: 18),
                      const SizedBox(width: 4),
                      Text('${prog.gold}',
                          style: const TextStyle(
                              color: Color(0xFFFBBF24),
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                // Active Battle Deck Summary Bar
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  color: const Color(0xFF111C33),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'تشكيلة المعركة: ${prog.activeDeck.length}/8 بطاقات',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9333EA).withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFC084FC)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.water_drop_rounded,
                                color: Color(0xFFE879F9), size: 15),
                            const SizedBox(width: 4),
                            Text(
                              'متوسط الإكسير: ${prog.averageDeckElixir.toStringAsFixed(1)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 3D Card Collection Grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.60,
                    ),
                    itemCount: kBattleCards.length,
                    itemBuilder: (_, i) {
                      final card = kBattleCards[i];
                      final lvl = prog.getCardLevel(card.id);
                      final unlocked = lvl > 0;
                      final inDeck = prog.activeDeck.contains(card.id);
                      final cost = unlocked
                          ? card.goldNeededForNext(lvl)
                          : card.unlockCost;
                      final canAfford = prog.gold >= cost;

                      return Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF15223B),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: inDeck
                                ? const Color(0xFFFBBF24)
                                : card.rarityColor.withValues(
                                    alpha: unlocked ? 0.85 : 0.3),
                            width: inDeck ? 2.4 : 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 3D Portrait Artwork
                            Expanded(
                              flex: 5,
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(14)),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(card.portraitAsset,
                                        fit: BoxFit.cover),
                                    if (!unlocked)
                                      Container(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        alignment: Alignment.center,
                                        child: const Icon(Icons.lock_rounded,
                                            color: Colors.white70, size: 32),
                                      ),
                                    // Elixir cost droplet
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        width: 26,
                                        height: 26,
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
                                              fontSize: 13),
                                        ),
                                      ),
                                    ),
                                    // Rarity + Level pill
                                    Positioned(
                                      top: 6,
                                      left: 6,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: card.rarityColor,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          unlocked
                                              ? 'Lv.$lvl • ${card.rarityAr}'
                                              : card.rarityAr,
                                          style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Card Info & Deck/Upgrade Actions
                            Expanded(
                              flex: 6,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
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
                                          color: card.rarityColor,
                                          fontSize: 10.5),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        if (!card.isSpell) ...[
                                          const Icon(Icons.favorite,
                                              color: Color(0xFF4ADE80),
                                              size: 12),
                                          Text(
                                            ' ${card.hpAt(unlocked ? lvl : 1).round()}',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        const Icon(Icons.flash_on,
                                            color: Color(0xFFF87171), size: 12),
                                        Text(
                                          ' ${card.damageAt(unlocked ? lvl : 1).round()}',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Expanded(
                                      child: Text(
                                        card.abilityAr,
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 9.8),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        if (unlocked)
                                          Expanded(
                                            child: SizedBox(
                                              height: 30,
                                              child: OutlinedButton(
                                                style: OutlinedButton.styleFrom(
                                                  padding: EdgeInsets.zero,
                                                  foregroundColor: inDeck
                                                      ? const Color(0xFFFBBF24)
                                                      : Colors.white70,
                                                  side: BorderSide(
                                                    color: inDeck
                                                        ? const Color(0xFFFBBF24)
                                                        : Colors.white24,
                                                  ),
                                                ),
                                                onPressed: () => StorageService
                                                    .instance
                                                    .toggleCardInDeck(card.id),
                                                child: Text(
                                                  inDeck ? 'بالتشكيلة' : 'تجهيز',
                                                  style: const TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.bold),
                                                ),
                                              ),
                                            ),
                                          ),
                                        if (unlocked) const SizedBox(width: 5),
                                        Expanded(
                                          child: SizedBox(
                                            height: 30,
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                padding: EdgeInsets.zero,
                                                backgroundColor: canAfford
                                                    ? (unlocked
                                                        ? const Color(0xFF22C55E)
                                                        : const Color(0xFFFBBF24))
                                                    : const Color(0xFF283548),
                                                foregroundColor: canAfford
                                                    ? Colors.black
                                                    : Colors.white54,
                                              ),
                                              onPressed: canAfford
                                                  ? () => StorageService
                                                      .instance
                                                      .unlockOrUpgradeCard(card)
                                                  : null,
                                              child: Text(
                                                unlocked
                                                    ? 'ترقية $cost'
                                                    : 'فتح $cost',
                                                style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w900),
                                              ),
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
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
