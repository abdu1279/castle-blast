import 'package:flutter_test/flutter_test.dart';
import 'package:castle_blast/game/arena_battle_engine.dart';
import 'package:castle_blast/models/castle_models.dart';

void main() {
  group('ArenaBattleEngine', () {
    test('regenerates elixir and doubles rate in final 60 seconds', () {
      final engine = ArenaBattleEngine(const PlayerProgress(), seed: 42, silentAudio: true);
      final initial = engine.playerElixir;
      for (int i = 0; i < 20; i++) {
        engine.update(0.05);
      }
      final normalGain = engine.playerElixir - initial;
      expect(normalGain, greaterThan(0.4));

      engine.timeLeft = 50.0;
      final beforeDouble = engine.playerElixir;
      for (int i = 0; i < 20; i++) {
        engine.update(0.05);
      }
      final doubleGain = engine.playerElixir - beforeDouble;
      expect(doubleGain, greaterThan(normalGain * 1.5));
    });

    test('enforces deployment zones for troops and allows spells anywhere', () {
      final engine = ArenaBattleEngine(const PlayerProgress(), seed: 1, silentAudio: true);
      engine.playerElixir = 10.0;
      final knight = engine.cardById('vanguard_knight');
      final fireRain = engine.cardById('fire_rain');

      // Troop allowed on player side, blocked on enemy side initially
      expect(engine.canDeployPlayerCard(knight, 0.25, 0.68), isTrue);
      expect(engine.canDeployPlayerCard(knight, 0.25, 0.28), isFalse);

      // Spell allowed anywhere including directly on enemy tower
      expect(engine.canDeployPlayerCard(fireRain, 0.24, 0.24), isTrue);
    });

    test('deploys card, deducts elixir, rotates deck, and spawns troop', () {
      final engine = ArenaBattleEngine(const PlayerProgress(), seed: 3, silentAudio: true);
      engine.playerElixir = 10.0;
      engine.hand[0] = 'vanguard_knight';
      final ok = engine.deployPlayerCard(0, 0.25, 0.65);
      expect(ok, isTrue);
      expect(engine.playerElixir, closeTo(7.0, 0.01));
      expect(engine.units.length, 1);
      expect(engine.units.first.team, Team.player);
    });

    test('destroying enemy main castle triggers instant 3-crown victory', () {
      final engine = ArenaBattleEngine(const PlayerProgress(), seed: 5, silentAudio: true);
      engine.playerElixir = 10.0;
      engine.hand[0] = 'fire_rain';
      final enemyMain = engine.towers.firstWhere((t) => t.id == 'e_main');
      enemyMain.hp = 50; // low HP so spell finishes it
      engine.deployPlayerCard(0, enemyMain.x, enemyMain.y);
      expect(engine.battleEnded, isTrue);
      expect(engine.playerWon, isTrue);
      expect(engine.playerCrowns, 3);
    });
  });

  group('PlayerProgress Arena Persistence', () {
    test('JSON round-trip preserves gold, trophies, deck, chests, and upgrades', () {
      const orig = PlayerProgress(
        gold: 2500,
        gems: 60,
        trophies: 320,
        wins: 11,
        selectedKingdomId: 2,
        multiplierTier: 2,
        upgradeLevels: {'castle_hp': 4, 'tower_dmg': 3},
        activeDeck: ['vanguard_knight', 'royal_archer', 'fire_mage', 'siege_golem'],
        chests: [BattleChest(id: 'c1', rarity: ChestRarity.royal, arenaId: 2)],
      );
      final dec = PlayerProgress.decode(orig.encode());
      expect(dec.gold, 2500);
      expect(dec.trophies, 320);
      expect(dec.goldMultiplier, 2.0);
      expect(dec.activeDeck.length, 4);
      expect(dec.chests.length, 1);
      expect(dec.chests.first.rarity, ChestRarity.royal);
    });
  });
}
