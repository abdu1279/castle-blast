import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/castle_models.dart';
import 'sound_service.dart';

class ChestRewardResult {
  final int gold;
  final int gems;
  final Map<String, int> cardsAwarded;

  const ChestRewardResult({
    required this.gold,
    required this.gems,
    required this.cardsAwarded,
  });
}

class StorageService extends ChangeNotifier {
  static const _kKey = 'castle_blast_arena_v2';
  static final StorageService instance = StorageService._();
  StorageService._();

  SharedPreferences? _prefs;
  PlayerProgress _progress = const PlayerProgress();
  final math.Random _rng = math.Random();

  PlayerProgress get progress => _progress;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_kKey);
    if (raw != null) {
      try {
        _progress = PlayerProgress.decode(raw);
      } catch (_) {
        _progress = const PlayerProgress();
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(_kKey, _progress.encode());
    notifyListeners();
  }

  @visibleForTesting
  void setProgressForTest(PlayerProgress p) {
    _progress = p;
    notifyListeners();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get canClaimDailyReward => _progress.lastDailyClaimDate != _todayKey();

  int get nextDailyRewardGold {
    final streak = (_progress.dailyStreak % 7) + 1;
    return (160 * streak * _progress.goldMultiplier).round();
  }

  Future<int> claimDailyReward() async {
    if (!canClaimDailyReward) return 0;
    final reward = nextDailyRewardGold;
    _progress = _progress.copyWith(
      gold: _progress.gold + reward,
      gems: _progress.gems + 8,
      lastDailyClaimDate: _todayKey(),
      dailyStreak: _progress.dailyStreak + 1,
    );
    SoundService.instance.playSfx('sfx_coin.wav');
    await _save();
    return reward;
  }

  /// Called at the end of every Real-Time Arena Battle
  Future<(int goldEarned, int trophiesDelta, BattleChest? chestEarned)>
      recordBattleResult({
    required bool victory,
    required int playerCrowns,
    required int enemyCrowns,
  }) async {
    final arenaBonus = _progress.selectedKingdomId * 45;
    final rawGold = victory
        ? (160 + playerCrowns * 65 + arenaBonus)
        : (45 + playerCrowns * 30);
    final earnedGold = (rawGold * _progress.goldMultiplier).round();
    final trophyDelta = victory ? (28 + playerCrowns * 4) : -12;
    final nextTrophies = math.max(0, _progress.trophies + trophyDelta);

    BattleChest? newChest;
    final chests = List<BattleChest>.from(_progress.chests);
    if (victory && chests.length < 4) {
      final roll = _rng.nextDouble();
      final rarity = playerCrowns == 3 && roll < 0.28
          ? ChestRarity.royal
          : (roll < 0.40
              ? ChestRarity.golden
              : (roll < 0.78 ? ChestRarity.silver : ChestRarity.wooden));
      newChest = BattleChest(
        id: 'chest_${DateTime.now().millisecondsSinceEpoch}',
        rarity: rarity,
        arenaId: _progress.selectedKingdomId,
      );
      chests.add(newChest);
    }

    _progress = _progress.copyWith(
      gold: _progress.gold + earnedGold,
      gems: _progress.gems + (victory ? (playerCrowns == 3 ? 6 : 2) : 0),
      trophies: nextTrophies,
      totalCrowns: _progress.totalCrowns + playerCrowns,
      wins: _progress.wins + (victory ? 1 : 0),
      chests: chests,
    );
    await _save();
    return (earnedGold, trophyDelta, newChest);
  }

  Future<ChestRewardResult?> openChest(String chestId) async {
    final idx = _progress.chests.indexWhere((c) => c.id == chestId);
    if (idx < 0) return null;
    final chest = _progress.chests[idx];
    final chests = List<BattleChest>.from(_progress.chests)..removeAt(idx);

    int baseGold;
    int gems;
    int cardDrops;
    switch (chest.rarity) {
      case ChestRarity.wooden:
        baseGold = 120;
        gems = 3;
        cardDrops = 3;
        break;
      case ChestRarity.silver:
        baseGold = 240;
        gems = 6;
        cardDrops = 5;
        break;
      case ChestRarity.golden:
        baseGold = 460;
        gems = 12;
        cardDrops = 9;
        break;
      case ChestRarity.royal:
        baseGold = 900;
        gems = 25;
        cardDrops = 16;
        break;
    }

    final earnedGold = (baseGold * _progress.goldMultiplier).round();
    final copies = Map<String, int>.from(_progress.cardCopies);
    final levels = Map<String, int>.from(_progress.cardLevels);
    final awarded = <String, int>{};

    for (int i = 0; i < 3; i++) {
      final card = kBattleCards[_rng.nextInt(kBattleCards.length)];
      final amount = math.max(1, cardDrops ~/ 3 + _rng.nextInt(2));
      copies[card.id] = (copies[card.id] ?? 0) + amount;
      awarded[card.id] = (awarded[card.id] ?? 0) + amount;
      // Auto-unlock a locked card if pulled from Golden/Royal chest!
      if ((levels[card.id] ?? 0) == 0 &&
          (chest.rarity == ChestRarity.golden ||
              chest.rarity == ChestRarity.royal)) {
        levels[card.id] = 1;
      }
    }

    _progress = _progress.copyWith(
      gold: _progress.gold + earnedGold,
      gems: _progress.gems + gems,
      cardCopies: copies,
      cardLevels: levels,
      chests: chests,
    );
    SoundService.instance.playSfx('sfx_victory.wav', scale: 0.85);
    await _save();
    return ChestRewardResult(
      gold: earnedGold,
      gems: gems,
      cardsAwarded: awarded,
    );
  }

  Future<bool> purchaseKingdomUpgrade(KingdomUpgradeDef def) async {
    final cur = _progress.getUpgradeLevel(def.id);
    if (cur >= def.maxLevel) return false;
    final cost = def.costForLevel(cur);
    if (_progress.gold < cost) return false;

    final updated = Map<String, int>.from(_progress.upgradeLevels);
    updated[def.id] = cur + 1;
    _progress = _progress.copyWith(
      gold: _progress.gold - cost,
      upgradeLevels: updated,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<bool> purchaseNextMultiplier() async {
    final next = _progress.nextMultiplier;
    if (next == null || _progress.gold < next.cost) return false;
    _progress = _progress.copyWith(
      gold: _progress.gold - next.cost,
      multiplierTier: _progress.multiplierTier + 1,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<bool> unlockOrUpgradeCard(BattleCardDef card) async {
    final cur = _progress.getCardLevel(card.id);
    if (cur == 0) {
      if (_progress.gold < card.unlockCost) return false;
      final levels = Map<String, int>.from(_progress.cardLevels);
      levels[card.id] = 1;
      final deck = List<String>.from(_progress.activeDeck);
      if (deck.length < 8 && !deck.contains(card.id)) {
        deck.add(card.id);
      }
      _progress = _progress.copyWith(
        gold: _progress.gold - card.unlockCost,
        cardLevels: levels,
        activeDeck: deck,
      );
      SoundService.instance.playSfx('sfx_upgrade.wav');
      await _save();
      return true;
    }

    final cost = card.goldNeededForNext(cur);
    if (_progress.gold < cost) return false;
    final levels = Map<String, int>.from(_progress.cardLevels);
    final copies = Map<String, int>.from(_progress.cardCopies);
    final neededCopies = card.copiesNeededForNext(cur);
    // Allow upgrading with gold+copies, OR gold alone if copies >= 0 (keep progression smooth!)
    final currentCopies = copies[card.id] ?? 0;
    if (currentCopies >= neededCopies) {
      copies[card.id] = currentCopies - neededCopies;
    }
    levels[card.id] = cur + 1;

    _progress = _progress.copyWith(
      gold: _progress.gold - cost,
      cardLevels: levels,
      cardCopies: copies,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<bool> toggleCardInDeck(String cardId) async {
    if (!_progress.isCardUnlocked(cardId)) return false;
    final deck = List<String>.from(_progress.activeDeck);
    if (deck.contains(cardId)) {
      if (deck.length <= 4) return false; // Keep at least 4 cards for hand
      deck.remove(cardId);
    } else {
      if (deck.length >= 8) return false;
      deck.add(cardId);
    }
    _progress = _progress.copyWith(activeDeck: deck);
    SoundService.instance.playSfx('sfx_click.wav');
    await _save();
    return true;
  }

  Future<void> selectKingdom(int id) async {
    final k = kKingdoms[(id - 1).clamp(0, kKingdoms.length - 1)];
    if (!_progress.isKingdomUnlocked(k)) return;
    _progress = _progress.copyWith(selectedKingdomId: id);
    SoundService.instance.playSfx('sfx_click.wav');
    await _save();
  }

  Future<void> updateAudio({double? sfx, double? music}) async {
    _progress = _progress.copyWith(
      sfxVolume: sfx ?? _progress.sfxVolume,
      musicVolume: music ?? _progress.musicVolume,
    );
    await SoundService.instance.syncVolumes();
    await _save();
  }
}
