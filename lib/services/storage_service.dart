import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/castle_models.dart';
import 'sound_service.dart';

class StorageService extends ChangeNotifier {
  static const _kKey = 'castle_blast_save_v1';
  static final StorageService instance = StorageService._();
  StorageService._();

  SharedPreferences? _prefs;
  PlayerProgress _progress = const PlayerProgress();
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

  /// For unit testing with an in-memory initial state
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

  int get nextDailyRewardCoins {
    final streak = (_progress.dailyStreak % 7) + 1;
    return (150 * streak * _progress.incomeMultiplier).round();
  }

  Future<int> claimDailyReward() async {
    if (!canClaimDailyReward) return 0;
    final reward = nextDailyRewardCoins;
    _progress = _progress.copyWith(
      coins: _progress.coins + reward,
      gems: _progress.gems + 5,
      lastDailyClaimDate: _todayKey(),
      dailyStreak: _progress.dailyStreak + 1,
    );
    SoundService.instance.playSfx('sfx_coin.wav');
    await _save();
    return reward;
  }

  Future<void> awardPuzzleCoins({
    required int rawCoins,
    required int score,
    required int linesCleared,
  }) async {
    final earned = (rawCoins * _progress.incomeMultiplier).round();
    _progress = _progress.copyWith(
      coins: _progress.coins + earned,
      bestPuzzleScore:
          score > _progress.bestPuzzleScore ? score : _progress.bestPuzzleScore,
      totalLinesCleared: _progress.totalLinesCleared + linesCleared,
    );
    await _save();
  }

  Future<void> awardBattleVictory({
    required int wave,
    required int rawCoins,
  }) async {
    final champBonus = _progress.isCardUnlocked('royal_champion') ? 1.25 : 1.0;
    final earned = (rawCoins * _progress.incomeMultiplier * champBonus).round();
    final nextWave = wave + 1;
    _progress = _progress.copyWith(
      coins: _progress.coins + earned,
      gems: _progress.gems + (wave % 5 == 0 ? 10 : 2),
      currentWave: nextWave > _progress.currentWave ? nextWave : _progress.currentWave,
      highestWaveCleared: wave > _progress.highestWaveCleared
          ? wave
          : _progress.highestWaveCleared,
    );
    await _save();
  }

  Future<bool> purchaseUpgrade(UpgradeDef def) async {
    final current = _progress.getUpgradeLevel(def.id);
    if (current >= def.maxLevel) return false;
    final cost = def.costForLevel(current);
    if (_progress.coins < cost) return false;

    final updated = Map<String, int>.from(_progress.upgradeLevels);
    updated[def.id] = current + 1;
    _progress = _progress.copyWith(
      coins: _progress.coins - cost,
      upgradeLevels: updated,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<bool> purchaseNextMultiplier() async {
    final next = _progress.nextMultiplierTier;
    if (next == null) return false;
    if (_progress.coins < next.cost) return false;

    _progress = _progress.copyWith(
      coins: _progress.coins - next.cost,
      multiplierTier: _progress.multiplierTier + 1,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<bool> unlockOrUpgradeCard(HeroCardDef card) async {
    final current = _progress.getCardLevel(card.id);
    final cost = current == 0 ? card.unlockCost : card.upgradeCost(current);
    if (_progress.coins < cost) return false;

    final updated = Map<String, int>.from(_progress.cardLevels);
    updated[card.id] = current + 1;
    _progress = _progress.copyWith(
      coins: _progress.coins - cost,
      cardLevels: updated,
    );
    SoundService.instance.playSfx('sfx_upgrade.wav');
    await _save();
    return true;
  }

  Future<void> selectKingdom(int kingdomId) async {
    final k = kKingdoms[(kingdomId - 1).clamp(0, kKingdoms.length - 1)];
    if (!_progress.isKingdomUnlocked(k)) return;
    _progress = _progress.copyWith(selectedKingdomId: kingdomId);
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
