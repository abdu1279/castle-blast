import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/castle_models.dart';
import '../services/sound_service.dart';

enum Team { player, enemy }

class ArenaTower {
  final String id;
  final Team team;
  final bool isMainCastle;
  final double x, y;
  double hp;
  final double maxHp;
  final double damage;
  final double range;
  double attackCooldown = 0;
  double hitFlash = 0;
  bool get alive => hp > 0;

  ArenaTower({
    required this.id,
    required this.team,
    required this.isMainCastle,
    required this.x,
    required this.y,
    required this.hp,
    required this.damage,
    required this.range,
  }) : maxHp = hp;
}

class ArenaUnit {
  final String uid;
  final BattleCardDef card;
  final Team team;
  double x, y;
  double hp;
  final double maxHp;
  final double damage;
  double attackCooldown = 0;
  double attackAnim = 0;
  double walkPhase = 0;
  double hitFlash = 0;
  double healFlash = 0;
  double facingX = 0;
  double facingY = -1;
  bool get alive => hp > 0;

  ArenaUnit({
    required this.uid,
    required this.card,
    required this.team,
    required this.x,
    required this.y,
    required this.hp,
    required this.damage,
  })  : maxHp = hp,
        facingY = team == Team.player ? -1 : 1;
}

class ArenaProjectile {
  final double startX, startY;
  final double targetX, targetY;
  final Team team;
  final double damage;
  final bool splash;
  final double splashRadius;
  final Color color;
  final bool isFireball;
  double progress = 0;
  final double speed;

  ArenaProjectile({
    required this.startX,
    required this.startY,
    required this.targetX,
    required this.targetY,
    required this.team,
    required this.damage,
    required this.color,
    this.splash = false,
    this.splashRadius = 0.09,
    this.isFireball = false,
    this.speed = 2.8,
  });
}

class ArenaEffect {
  final double x, y;
  final double maxRadius;
  final Color color;
  final bool isHeal;
  double life;
  final double maxLife;

  ArenaEffect({
    required this.x,
    required this.y,
    required this.maxRadius,
    required this.color,
    this.isHeal = false,
    this.life = 0.65,
  }) : maxLife = life;
}

class ArenaParticle {
  double x, y, vx, vy, life, maxLife, size;
  final Color color;
  ArenaParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
  }) : maxLife = life;
}

class FloatingDmg {
  double x, y, life;
  final String text;
  final Color color;
  FloatingDmg(this.x, this.y, this.text, this.color) : life = 0.9;
}

class ArenaBattleEngine extends ChangeNotifier {
  final PlayerProgress progress;
  final math.Random _rng;
  final bool silentAudio;

  late List<ArenaTower> towers;
  final List<ArenaUnit> units = [];
  final List<ArenaProjectile> projectiles = [];
  final List<ArenaEffect> effects = [];
  final List<ArenaParticle> particles = [];
  final List<FloatingDmg> floatingDmgs = [];

  // Hand & Deck rotation
  final List<String> _deckQueue = [];
  final List<String> hand = [];
  String nextCardId = 'vanguard_knight';

  // Resources & Battle State
  double playerElixir = 5.0;
  double enemyElixir = 5.0;
  static const double maxElixir = 10.0;
  double timeLeft = 150.0; // 2:30 match
  double worldTime = 0;
  double shakeTimer = 0;
  double _aiThinkTimer = 1.6;
  int _uidCounter = 0;

  int playerCrowns = 0;
  int enemyCrowns = 0;
  bool battleEnded = false;
  bool playerWon = false;
  String? announcementAr;
  double announcementTimer = 0;
  bool _doubleElixirAnnounced = false;

  ArenaBattleEngine(this.progress, {int? seed, this.silentAudio = false})
      : _rng = math.Random(seed) {
    _initTowers();
    _initDeck();
  }

  void _playSfx(String file, {double scale = 0.65}) {
    if (silentAudio) return;
    SoundService.instance.playSfx(file, scale: scale);
  }

  void _initTowers() {
    final pMainHp = progress.mainCastleMaxHp;
    final pGuardHp = progress.guardTowerMaxHp;
    final pDmg = progress.towerAttackDamage;

    // Enemy scales smoothly with selected Kingdom/Arena & player level
    final enemyScale = 0.88 + (progress.selectedKingdomId - 1) * 0.16;
    final eMainHp = pMainHp * enemyScale;
    final eGuardHp = pGuardHp * enemyScale;
    final eDmg = pDmg * (0.85 + (progress.selectedKingdomId - 1) * 0.10);

    towers = [
      // Enemy Kingdom (Top)
      ArenaTower(
        id: 'e_main',
        team: Team.enemy,
        isMainCastle: true,
        x: 0.50,
        y: 0.12,
        hp: eMainHp,
        damage: eDmg * 1.15,
        range: 0.25,
      ),
      ArenaTower(
        id: 'e_left',
        team: Team.enemy,
        isMainCastle: false,
        x: 0.24,
        y: 0.24,
        hp: eGuardHp,
        damage: eDmg,
        range: 0.24,
      ),
      ArenaTower(
        id: 'e_right',
        team: Team.enemy,
        isMainCastle: false,
        x: 0.76,
        y: 0.24,
        hp: eGuardHp,
        damage: eDmg,
        range: 0.24,
      ),

      // Player Kingdom (Bottom)
      ArenaTower(
        id: 'p_main',
        team: Team.player,
        isMainCastle: true,
        x: 0.50,
        y: 0.88,
        hp: pMainHp,
        damage: pDmg * 1.15,
        range: 0.25,
      ),
      ArenaTower(
        id: 'p_left',
        team: Team.player,
        isMainCastle: false,
        x: 0.24,
        y: 0.76,
        hp: pGuardHp,
        damage: pDmg,
        range: 0.24,
      ),
      ArenaTower(
        id: 'p_right',
        team: Team.player,
        isMainCastle: false,
        x: 0.76,
        y: 0.76,
        hp: pGuardHp,
        damage: pDmg,
        range: 0.24,
      ),
    ];
  }

  void _initDeck() {
    final ids = List<String>.from(progress.activeDeck);
    if (ids.length < 4) {
      for (final c in kBattleCards) {
        if (!ids.contains(c.id)) ids.add(c.id);
        if (ids.length >= 6) break;
      }
    }
    ids.shuffle(_rng);
    hand.addAll(ids.take(4));
    _deckQueue.addAll(ids.skip(4));
    if (_deckQueue.isEmpty) {
      _deckQueue.add(hand.first);
    }
    nextCardId = _deckQueue.first;
  }

  BattleCardDef cardById(String id) =>
      kBattleCards.firstWhere((c) => c.id == id, orElse: () => kBattleCards.first);

  bool isDoubleElixir() => timeLeft <= 60.0;

  /// Returns true if (x, y) is a valid drop spot for the player's card
  bool canDeployPlayerCard(BattleCardDef card, double x, double y) {
    if (battleEnded) return false;
    if (playerElixir < card.elixirCost) return false;
    if (card.isSpell) {
      return x >= 0.06 && x <= 0.94 && y >= 0.08 && y <= 0.92;
    }
    if (x < 0.08 || x > 0.92 || y > 0.86) return false;
    // Standard player half below the river
    if (y >= 0.54) return true;
    // Pocket deployment unlocked if enemy guard tower on that side fell!
    final enemyLeftAlive = towers.firstWhere((t) => t.id == 'e_left').alive;
    final enemyRightAlive = towers.firstWhere((t) => t.id == 'e_right').alive;
    if (y >= 0.32 && x < 0.50 && !enemyLeftAlive) return true;
    if (y >= 0.32 && x >= 0.50 && !enemyRightAlive) return true;
    return false;
  }

  bool deployPlayerCard(int handIndex, double x, double y) {
    if (handIndex < 0 || handIndex >= hand.length) return false;
    final cardId = hand[handIndex];
    final card = cardById(cardId);
    if (!canDeployPlayerCard(card, x, y)) return false;

    playerElixir = (playerElixir - card.elixirCost).clamp(0.0, maxElixir);
    _spawnCardEffect(card, Team.player, x, y,
        level: math.max(1, progress.getCardLevel(card.id)));

    // Rotate card through deck
    final played = hand[handIndex];
    if (_deckQueue.isNotEmpty) {
      hand[handIndex] = _deckQueue.removeAt(0);
    }
    _deckQueue.add(played);
    nextCardId = _deckQueue.first;

    notifyListeners();
    return true;
  }

  void _spawnCardEffect(
    BattleCardDef card,
    Team team,
    double x,
    double y, {
    required int level,
  }) {
    final troopMult = team == Team.player ? progress.troopPowerMultiplier : 1.0;
    final spellMult = team == Team.player ? progress.spellPowerMultiplier : 1.0;

    if (card.type == CardType.spellDamage) {
      final dmg = card.damageAt(level) * spellMult;
      effects.add(ArenaEffect(
        x: x,
        y: y,
        maxRadius: card.attackRange,
        color: const Color(0xFFFF6D00),
        life: 0.75,
      ));
      _spawnParticles(x, y, 22, const Color(0xFFFF6D00));
      shakeTimer = 0.25;
      _playSfx('sfx_castle_hit.wav', scale: 0.85);
      // Damage enemy units and towers inside radius
      for (final u in units) {
        if (u.team != team && u.alive && _dist(x, y, u.x, u.y) <= card.attackRange) {
          _damageUnit(u, dmg);
        }
      }
      for (final t in towers) {
        if (t.team != team && t.alive && _dist(x, y, t.x, t.y) <= card.attackRange + 0.05) {
          _damageTower(t, dmg * 0.65);
        }
      }
      return;
    }

    if (card.type == CardType.spellHeal) {
      final heal = card.damageAt(level) * spellMult;
      effects.add(ArenaEffect(
        x: x,
        y: y,
        maxRadius: card.attackRange,
        color: const Color(0xFF22C55E),
        isHeal: true,
        life: 0.9,
      ));
      _spawnParticles(x, y, 16, const Color(0xFF4ADE80));
      _playSfx('sfx_upgrade.wav', scale: 0.75);
      for (final u in units) {
        if (u.team == team && u.alive && _dist(x, y, u.x, u.y) <= card.attackRange) {
          u.hp = (u.hp + heal).clamp(0, u.maxHp);
          u.healFlash = 0.45;
          floatingDmgs.add(FloatingDmg(u.x, u.y - 0.03, '+${heal.round()}', const Color(0xFF4ADE80)));
        }
      }
      return;
    }

    // Spawn Troop(s)
    final hp = card.hpAt(level) * troopMult;
    final dmg = card.damageAt(level) * troopMult;
    for (int i = 0; i < card.spawnCount; i++) {
      final ox = card.spawnCount == 1 ? 0.0 : (i == 0 ? -0.035 : 0.035);
      units.add(ArenaUnit(
        uid: 'u_${_uidCounter++}',
        card: card,
        team: team,
        x: (x + ox).clamp(0.08, 0.92),
        y: y.clamp(0.14, 0.86),
        hp: hp,
        damage: dmg,
      ));
    }
    _spawnParticles(x, y, 10, team == Team.player ? const Color(0xFF38BDF8) : const Color(0xFFEF4444));
    _playSfx('sfx_place.wav', scale: 0.75);
  }

  void showAnnouncement(String text, {double duration = 2.4}) {
    announcementAr = text;
    announcementTimer = duration;
  }

  void update(double dt) {
    if (battleEnded) return;
    dt = dt.clamp(0.0, 0.05);
    worldTime += dt;
    timeLeft = math.max(0.0, timeLeft - dt);
    if (shakeTimer > 0) shakeTimer = math.max(0.0, shakeTimer - dt);
    if (announcementTimer > 0) {
      announcementTimer -= dt;
      if (announcementTimer <= 0) announcementAr = null;
    }

    if (isDoubleElixir() && !_doubleElixirAnnounced) {
      _doubleElixirAnnounced = true;
      showAnnouncement('إكسير مضاعف ×2! الدقيقة الحاسمة!', duration: 2.8);
      _playSfx('sfx_combo.wav', scale: 0.8);
    }

    final elixirRate = (isDoubleElixir() ? 1.05 : 0.56);
    playerElixir = (playerElixir + elixirRate * progress.elixirRegenMultiplier * dt)
        .clamp(0.0, maxElixir);
    final aiElixirScale = 0.85 + (progress.selectedKingdomId - 1) * 0.06;
    enemyElixir = (enemyElixir + elixirRate * aiElixirScale * dt)
        .clamp(0.0, maxElixir);

    _updateEnemyAI(dt);
    _updateTowers(dt);
    _updateUnits(dt);
    _updateProjectiles(dt);
    _updateEffectsAndParticles(dt);

    if (timeLeft <= 0 && !battleEnded) {
      _resolveTimeout();
    }

    notifyListeners();
  }

  void _updateEnemyAI(double dt) {
    _aiThinkTimer -= dt;
    if (_aiThinkTimer > 0) return;
    _aiThinkTimer = (2.2 - progress.selectedKingdomId * 0.14).clamp(1.1, 2.2);

    // Check if player units are threatening top half
    ArenaUnit? threat;
    for (final u in units) {
      if (u.team == Team.player && u.alive && u.y < 0.55) {
        if (threat == null || u.y < threat.y) threat = u;
      }
    }

    final aiPool = kBattleCards.where((c) => !c.isSpell && c.elixirCost <= enemyElixir).toList();
    if (aiPool.isEmpty) return;

    // Wait for a stronger push occasionally unless defending
    if (threat == null && enemyElixir < 5.5 && _rng.nextDouble() < 0.55) return;

    final chosen = aiPool[_rng.nextInt(aiPool.length)];
    enemyElixir = (enemyElixir - chosen.elixirCost).clamp(0.0, maxElixir);

    double spawnX;
    double spawnY;
    if (threat != null) {
      spawnX = threat.x.clamp(0.18, 0.82);
      spawnY = math.max(0.24, threat.y - 0.10).clamp(0.22, 0.44);
    } else {
      spawnX = _rng.nextBool() ? 0.25 : 0.75;
      spawnY = chosen.type == CardType.siegeTank ? 0.22 : 0.38;
    }

    final aiLevel = math.max(1, progress.selectedKingdomId);
    _spawnCardEffect(chosen, Team.enemy, spawnX, spawnY, level: aiLevel);
  }

  void _updateTowers(double dt) {
    for (final t in towers) {
      if (!t.alive) continue;
      if (t.hitFlash > 0) t.hitFlash = math.max(0, t.hitFlash - dt);
      if (t.attackCooldown > 0) {
        t.attackCooldown -= dt;
        continue;
      }
      // Find closest living opposing unit in range
      ArenaUnit? best;
      double bestD = t.range;
      for (final u in units) {
        if (u.team != t.team && u.alive) {
          final d = _dist(t.x, t.y, u.x, u.y);
          if (d <= bestD) {
            bestD = d;
            best = u;
          }
        }
      }
      if (best != null) {
        t.attackCooldown = 0.85;
        projectiles.add(ArenaProjectile(
          startX: t.x,
          startY: t.y,
          targetX: best.x,
          targetY: best.y,
          team: t.team,
          damage: t.damage,
          color: t.team == Team.player
              ? const Color(0xFF38BDF8)
              : const Color(0xFFFF6B6B),
          speed: 3.4,
        ));
        _playSfx('sfx_arrow.wav', scale: 0.28);
      }
    }
  }

  void _updateUnits(double dt) {
    for (final u in units) {
      if (!u.alive) continue;
      if (u.hitFlash > 0) u.hitFlash = math.max(0, u.hitFlash - dt);
      if (u.healFlash > 0) u.healFlash = math.max(0, u.healFlash - dt);
      if (u.attackAnim > 0) u.attackAnim = math.max(0, u.attackAnim - dt);
      if (u.attackCooldown > 0) u.attackCooldown -= dt;

      // 1. Acquire target (Unit or Tower)
      ArenaUnit? targetUnit;
      if (!u.card.targetsBuildingsOnly) {
        double bestU = 0.26; // agro detection range
        for (final other in units) {
          if (other.team != u.team && other.alive) {
            final d = _dist(u.x, u.y, other.x, other.y);
            if (d < bestU) {
              bestU = d;
              targetUnit = other;
            }
          }
        }
      }

      ArenaTower? targetTower;
      double bestT = 999.0;
      for (final t in towers) {
        if (t.team != u.team && t.alive) {
          final d = _dist(u.x, u.y, t.x, t.y);
          if (d < bestT) {
            bestT = d;
            targetTower = t;
          }
        }
      }

      double tx, ty;
      double distToTarget;
      bool hittingUnit = false;
      if (targetUnit != null &&
          (targetTower == null || _dist(u.x, u.y, targetUnit.x, targetUnit.y) < bestT)) {
        tx = targetUnit.x;
        ty = targetUnit.y;
        distToTarget = _dist(u.x, u.y, tx, ty);
        hittingUnit = true;
      } else if (targetTower != null) {
        tx = targetTower.x;
        ty = targetTower.y;
        distToTarget = _dist(u.x, u.y, tx, ty) - 0.045;
      } else {
        continue;
      }

      // 2. Attack if within range!
      if (distToTarget <= u.card.attackRange) {
        if (u.attackCooldown <= 0) {
          u.attackCooldown = u.card.attackInterval;
          u.attackAnim = 0.25;
          if (u.card.type == CardType.rangedTroop) {
            projectiles.add(ArenaProjectile(
              startX: u.x,
              startY: u.y,
              targetX: tx,
              targetY: ty,
              team: u.team,
              damage: u.damage,
              splash: u.card.splashDamage,
              isFireball: u.card.id == 'fire_mage',
              color: u.card.id == 'fire_mage'
                  ? const Color(0xFFFF6D00)
                  : const Color(0xFFFDE047),
              speed: 3.1,
            ));
            _playSfx('sfx_arrow.wav', scale: 0.3);
          } else {
            // Melee hit (with cleave splash if Hero)
            if (u.card.splashDamage) {
              for (final other in units) {
                if (other.team != u.team &&
                    other.alive &&
                    _dist(tx, ty, other.x, other.y) <= 0.09) {
                  _damageUnit(other, u.damage);
                }
              }
              if (!hittingUnit && targetTower != null) {
                _damageTower(targetTower, u.damage);
              }
            } else if (hittingUnit && targetUnit != null) {
              _damageUnit(targetUnit, u.damage);
            } else if (targetTower != null) {
              _damageTower(targetTower, u.damage);
            }
            _playSfx('sfx_hit.wav', scale: 0.35);
          }
        }
        continue;
      }

      // 3. Move toward target — routing through the nearest stone bridge across the river!
      double moveX = tx;
      double moveY = ty;
      final needsCrossRiver = (u.y > 0.53 && ty < 0.47) || (u.y < 0.47 && ty > 0.53);
      if (needsCrossRiver) {
        final bridgeX = (u.x - 0.25).abs() <= (u.x - 0.75).abs() ? 0.25 : 0.75;
        if ((u.x - bridgeX).abs() > 0.04) {
          moveX = bridgeX;
          moveY = u.y > 0.50 ? 0.53 : 0.47;
        }
      }

      final dx = moveX - u.x;
      final dy = moveY - u.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len > 0.001) {
        u.facingX = dx / len;
        u.facingY = dy / len;
        u.x = (u.x + u.facingX * u.card.moveSpeed * dt).clamp(0.08, 0.92);
        u.y = (u.y + u.facingY * u.card.moveSpeed * dt).clamp(0.10, 0.90);
        u.walkPhase += dt * 11.0;
      }
    }

    // Soft unit separation so troops don't stack identically on 1 pixel
    for (int i = 0; i < units.length; i++) {
      final a = units[i];
      if (!a.alive) continue;
      for (int j = i + 1; j < units.length; j++) {
        final b = units[j];
        if (!b.alive) continue;
        final dx = a.x - b.x;
        final dy = a.y - b.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > 0.0001 && d < 0.036) {
          final push = (0.036 - d) * 0.4;
          a.x = (a.x + (dx / d) * push).clamp(0.08, 0.92);
          b.x = (b.x - (dx / d) * push).clamp(0.08, 0.92);
        }
      }
    }

    units.removeWhere((u) => !u.alive);
  }

  void _updateProjectiles(double dt) {
    for (int i = projectiles.length - 1; i >= 0; i--) {
      final p = projectiles[i];
      p.progress += dt * p.speed;
      if (p.progress >= 1.0) {
        if (p.splash) {
          effects.add(ArenaEffect(
            x: p.targetX,
            y: p.targetY,
            maxRadius: p.splashRadius,
            color: p.color,
            life: 0.4,
          ));
          _spawnParticles(p.targetX, p.targetY, 10, p.color);
        }
        bool hitAny = false;
        for (final u in units) {
          if (u.team != p.team &&
              u.alive &&
              _dist(p.targetX, p.targetY, u.x, u.y) <=
                  (p.splash ? p.splashRadius : 0.06)) {
            _damageUnit(u, p.damage);
            hitAny = true;
            if (!p.splash) break;
          }
        }
        if (!hitAny || p.splash) {
          for (final t in towers) {
            if (t.team != p.team &&
                t.alive &&
                _dist(p.targetX, p.targetY, t.x, t.y) <=
                    (p.splash ? p.splashRadius + 0.04 : 0.08)) {
              _damageTower(t, p.damage);
              if (!p.splash) break;
            }
          }
        }
        projectiles.removeAt(i);
      }
    }
  }

  void _damageUnit(ArenaUnit u, double dmg) {
    if (!u.alive) return;
    u.hp -= dmg;
    u.hitFlash = 0.14;
    floatingDmgs.add(FloatingDmg(u.x, u.y - 0.025, '-${dmg.round()}', Colors.white));
    if (u.hp <= 0) {
      _spawnParticles(u.x, u.y, 9, u.card.accentColor);
    }
  }

  void _damageTower(ArenaTower t, double dmg) {
    if (!t.alive) return;
    t.hp = math.max(0, t.hp - dmg);
    t.hitFlash = 0.16;
    floatingDmgs.add(FloatingDmg(t.x, t.y - 0.04, '-${dmg.round()}', const Color(0xFFFDE047)));
    if (t.hp <= 0) {
      // Tower destroyed!
      shakeTimer = 0.45;
      _spawnParticles(t.x, t.y, 28, const Color(0xFFF59E0B));
      effects.add(ArenaEffect(
        x: t.x,
        y: t.y,
        maxRadius: 0.14,
        color: const Color(0xFFF59E0B),
        life: 0.7,
      ));
      _playSfx('sfx_castle_hit.wav', scale: 1.0);

      if (t.team == Team.enemy) {
        if (t.isMainCastle) {
          playerCrowns = 3;
          _endBattle(won: true);
        } else {
          playerCrowns = math.min(3, playerCrowns + 1);
          showAnnouncement('تم تدمير برج الخصم! +1 تاج', duration: 2.0);
        }
      } else {
        if (t.isMainCastle) {
          enemyCrowns = 3;
          _endBattle(won: false);
        } else {
          enemyCrowns = math.min(3, enemyCrowns + 1);
          showAnnouncement('تحذير! سقط أحد أبراجك!', duration: 2.0);
        }
      }
    }
  }

  void _resolveTimeout() {
    if (playerCrowns != enemyCrowns) {
      _endBattle(won: playerCrowns > enemyCrowns);
    } else {
      // Tie-breaker: higher total remaining tower HP percentage wins
      final pSum = towers.where((t) => t.team == Team.player).fold(0.0, (a, b) => a + b.hp);
      final eSum = towers.where((t) => t.team == Team.enemy).fold(0.0, (a, b) => a + b.hp);
      _endBattle(won: pSum >= eSum);
    }
  }

  void _endBattle({required bool won}) {
    if (battleEnded) return;
    battleEnded = true;
    playerWon = won;
    _playSfx(won ? 'sfx_victory.wav' : 'sfx_defeat.wav', scale: 0.9);
    notifyListeners();
  }

  void _spawnParticles(double x, double y, int count, Color c) {
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final spd = 0.04 + _rng.nextDouble() * 0.14;
      particles.add(ArenaParticle(
        x: x,
        y: y,
        vx: math.cos(a) * spd,
        vy: math.sin(a) * spd,
        life: 0.25 + _rng.nextDouble() * 0.35,
        size: 2.5 + _rng.nextDouble() * 3.5,
        color: c,
      ));
    }
  }

  void _updateEffectsAndParticles(double dt) {
    for (int i = effects.length - 1; i >= 0; i--) {
      effects[i].life -= dt;
      if (effects[i].life <= 0) effects.removeAt(i);
    }
    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.life <= 0) particles.removeAt(i);
    }
    for (int i = floatingDmgs.length - 1; i >= 0; i--) {
      floatingDmgs[i].y -= 0.045 * dt;
      floatingDmgs[i].life -= dt;
      if (floatingDmgs[i].life <= 0) floatingDmgs.removeAt(i);
    }
  }

  double _dist(double x1, double y1, double x2, double y2) =>
      math.sqrt(math.pow(x1 - x2, 2) + math.pow(y1 - y2, 2));
}
