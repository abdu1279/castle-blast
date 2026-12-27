import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/castle_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/castle_painter.dart';

enum BattleEnemyType { infantry, armored, fast, heavy, siege, elite, boss }

class BattleEnemy {
  final BattleEnemyType type;
  double x; // 0.12 .. 0.88 normalized width
  double y; // 1.0 (bottom) -> 0.26 (castle gate)
  double hp;
  final double maxHp;
  final double speed;
  final double damage;
  final double radius;
  double attackCooldown = 0;
  double hitFlash = 0;

  BattleEnemy({
    required this.type,
    required this.x,
    required this.y,
    required this.hp,
    required this.speed,
    required this.damage,
    required this.radius,
  }) : maxHp = hp;

  Color get color {
    switch (type) {
      case BattleEnemyType.infantry:
        return const Color(0xFFEF4444);
      case BattleEnemyType.armored:
        return const Color(0xFF64748B);
      case BattleEnemyType.fast:
        return const Color(0xFFF59E0B);
      case BattleEnemyType.heavy:
        return const Color(0xFF7C3AED);
      case BattleEnemyType.siege:
        return const Color(0xFF92400E);
      case BattleEnemyType.elite:
        return const Color(0xFFEC4899);
      case BattleEnemyType.boss:
        return const Color(0xFFDC2626);
    }
  }
}

class BattleProjectile {
  double x, y;
  final double targetX, targetY;
  final double damage;
  final Color color;
  final bool isFire;
  double progress = 0;

  BattleProjectile({
    required this.x,
    required this.y,
    required this.targetX,
    required this.targetY,
    required this.damage,
    required this.color,
    this.isFire = false,
  });
}

class BattleScreen extends StatefulWidget {
  final int wave;
  const BattleScreen({super.key, required this.wave});

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  Duration _last = Duration.zero;
  final math.Random _rng = math.Random();

  late PlayerProgress _prog;
  double _castleHp = 400;
  double _castleMaxHp = 400;
  double _castleFlash = 0;
  double _time = 0;
  double _fireCooldown = 0;
  double _volleyCooldown = 0;
  double _repairCooldown = 0;

  final List<BattleEnemyType> _spawnQueue = [];
  double _spawnTimer = 0.6;
  final List<BattleEnemy> _enemies = [];
  final List<BattleProjectile> _projectiles = [];

  int _kills = 0;
  int _totalEnemies = 0;
  bool _battleEnded = false;
  bool _victory = false;
  int _earnedCoins = 0;

  @override
  void initState() {
    super.initState();
    _prog = StorageService.instance.progress;
    _castleMaxHp = _prog.totalCastleMaxHp;
    _castleHp = _castleMaxHp;
    _buildWaveQueue(widget.wave);
    _totalEnemies = _spawnQueue.length;
    _ticker = createTicker(_tick)..start();
  }

  void _buildWaveQueue(int w) {
    final baseCount = 6 + w * 2;
    for (int i = 0; i < baseCount; i++) {
      if (w >= 6 && i % 6 == 0) {
        _spawnQueue.add(BattleEnemyType.elite);
      } else if (w >= 4 && i % 5 == 0) {
        _spawnQueue.add(BattleEnemyType.siege);
      } else if (w >= 3 && i % 4 == 0) {
        _spawnQueue.add(BattleEnemyType.heavy);
      } else if (w >= 2 && i % 3 == 0) {
        _spawnQueue.add(BattleEnemyType.fast);
      } else if (i % 2 == 0) {
        _spawnQueue.add(BattleEnemyType.armored);
      } else {
        _spawnQueue.add(BattleEnemyType.infantry);
      }
    }
    if (w % 5 == 0) {
      _spawnQueue.add(BattleEnemyType.boss);
    }
  }

  BattleEnemy _createEnemy(BattleEnemyType type) {
    final w = widget.wave;
    final scale = 1.0 + (w - 1) * 0.22;
    final x = 0.16 + _rng.nextDouble() * 0.68;
    switch (type) {
      case BattleEnemyType.infantry:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 45 * scale, speed: 0.085, damage: 10 * scale, radius: 13);
      case BattleEnemyType.armored:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 95 * scale, speed: 0.062, damage: 14 * scale, radius: 15);
      case BattleEnemyType.fast:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 38 * scale, speed: 0.14, damage: 9 * scale, radius: 12);
      case BattleEnemyType.heavy:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 165 * scale, speed: 0.048, damage: 22 * scale, radius: 18);
      case BattleEnemyType.siege:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 230 * scale, speed: 0.036, damage: 34 * scale, radius: 22);
      case BattleEnemyType.elite:
        return BattleEnemy(type: type, x: x, y: 0.96, hp: 190 * scale, speed: 0.09, damage: 25 * scale, radius: 17);
      case BattleEnemyType.boss:
        return BattleEnemy(type: type, x: 0.5, y: 0.96, hp: 620 * scale, speed: 0.032, damage: 52 * scale, radius: 30);
    }
  }

  void _triggerVolley() {
    if (_battleEnded || _volleyCooldown > 0 || _enemies.isEmpty) return;
    _volleyCooldown = 8.0;
    SoundService.instance.playSfx('sfx_arrow.wav', scale: 1.1);
    final dmg = _prog.volleyDamage;
    for (final e in _enemies) {
      _projectiles.add(BattleProjectile(
        x: 0.5,
        y: 0.24,
        targetX: e.x,
        targetY: e.y,
        damage: dmg,
        color: const Color(0xFFFF6D00),
        isFire: true,
      ));
    }
  }

  void _triggerRepair() {
    if (_battleEnded || _repairCooldown > 0) return;
    _repairCooldown = 10.0;
    SoundService.instance.playSfx('sfx_upgrade.wav', scale: 0.8);
    _castleHp = (_castleHp + _castleMaxHp * 0.18).clamp(0, _castleMaxHp);
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _last = elapsed;
    if (_battleEnded) return;

    _time += dt;
    if (_castleFlash > 0) _castleFlash -= dt;
    if (_volleyCooldown > 0) _volleyCooldown = math.max(0, _volleyCooldown - dt);
    if (_repairCooldown > 0) _repairCooldown = math.max(0, _repairCooldown - dt);

    // Passive castle wall repair
    if (_castleHp < _castleMaxHp) {
      _castleHp = (_castleHp + _prog.repairPerSecond * dt).clamp(0, _castleMaxHp);
    }

    // Spawn enemies
    if (_spawnQueue.isNotEmpty) {
      _spawnTimer -= dt;
      if (_spawnTimer <= 0) {
        _enemies.add(_createEnemy(_spawnQueue.removeAt(0)));
        _spawnTimer = (1.15 - widget.wave * 0.03).clamp(0.42, 1.15);
      }
    }

    // Automatic Castle Archers & Towers firing
    _fireCooldown -= dt;
    if (_fireCooldown <= 0 && _enemies.isNotEmpty) {
      _fireCooldown = (0.78 / _prog.attackSpeedMultiplier).clamp(0.18, 0.8);
      final sorted = [..._enemies]..sort((a, b) => a.y.compareTo(b.y));
      final shots = (_prog.defenderCount / 2).ceil().clamp(1, 4);
      final dmgPerShot = _prog.totalAttackPower / math.max(1, shots * 0.65);
      for (int i = 0; i < math.min(shots, sorted.length); i++) {
        final target = sorted[i];
        final startX = 0.25 + (i / math.max(1, shots)) * 0.5;
        _projectiles.add(BattleProjectile(
          x: startX,
          y: 0.25,
          targetX: target.x,
          targetY: target.y,
          damage: dmgPerShot,
          color: const Color(0xFFFDE047),
        ));
      }
      SoundService.instance.playSfx('sfx_arrow.wav', scale: 0.4);
    }

    // Update projectiles
    for (int i = _projectiles.length - 1; i >= 0; i--) {
      final p = _projectiles[i];
      p.progress += dt * 3.4;
      if (p.progress >= 1.0) {
        // Apply splash/direct hit
        for (final e in _enemies) {
          final dist = math.sqrt(math.pow(e.x - p.targetX, 2) + math.pow(e.y - p.targetY, 2));
          if (dist < (p.isFire ? 0.14 : 0.08)) {
            e.hp -= p.damage;
            e.hitFlash = 0.12;
            if (!p.isFire) break;
          }
        }
        SoundService.instance.playSfx('sfx_hit.wav', scale: 0.35);
        _projectiles.removeAt(i);
      }
    }

    // Update enemies
    final reduction = 1.0 - (_prog.armorReductionPct / 100.0);
    for (int i = _enemies.length - 1; i >= 0; i--) {
      final e = _enemies[i];
      if (e.hitFlash > 0) e.hitFlash -= dt;
      if (e.hp <= 0) {
        _enemies.removeAt(i);
        _kills++;
        continue;
      }
      if (e.y > 0.30) {
        e.y -= e.speed * dt;
      } else {
        e.attackCooldown -= dt;
        if (e.attackCooldown <= 0) {
          e.attackCooldown = 1.15;
          _castleHp = (_castleHp - e.damage * reduction).clamp(0, _castleMaxHp);
          _castleFlash = 0.16;
          SoundService.instance.playSfx('sfx_castle_hit.wav', scale: 0.55);
        }
      }
    }

    // Check defeat / victory
    if (_castleHp <= 0) {
      _finishBattle(won: false);
    } else if (_spawnQueue.isEmpty && _enemies.isEmpty) {
      _finishBattle(won: true);
    }

    if (mounted) setState(() {});
  }

  Future<void> _finishBattle({required bool won}) async {
    if (_battleEnded) return;
    _battleEnded = true;
    _victory = won;
    if (won) {
      final raw = 120 + widget.wave * 55 + (widget.wave % 5 == 0 ? 250 : 0);
      final champBonus = _prog.isCardUnlocked('royal_champion') ? 1.25 : 1.0;
      _earnedCoins = (raw * _prog.incomeMultiplier * champBonus).round();
      await StorageService.instance
          .awardBattleVictory(wave: widget.wave, rawCoins: raw);
      SoundService.instance.playSfx('sfx_victory.wav');
    } else {
      SoundService.instance.playSfx('sfx_defeat.wav');
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kingdom = _prog.currentKingdom;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1120),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Kingdom backdrop
            Image.asset(kingdom.bgAsset, fit: BoxFit.cover),
            Container(color: Colors.black.withValues(alpha: 0.42)),

            // Animated Battlefield Canvas (Castle + Enemies + Arrows)
            CustomPaint(
              painter: _BattlefieldPainter(
                castleLevel: _prog.castleLevel,
                kingdom: kingdom,
                time: _time,
                defenderCount: _prog.defenderCount,
                castleFlash: _castleFlash > 0,
                enemies: _enemies,
                projectiles: _projectiles,
              ),
            ),

            // Top Battle HUD
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFFBBF24)),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      widget.wave % 5 == 0
                                          ? 'موجة الزعيم #${widget.wave}'
                                          : 'الموجة #${widget.wave}',
                                      style: const TextStyle(
                                        color: Color(0xFFFBBF24),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'الأعداء: $_kills / $_totalEnemies',
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: (_castleHp / _castleMaxHp)
                                        .clamp(0.0, 1.0),
                                    minHeight: 10,
                                    backgroundColor: Colors.white12,
                                    valueColor: const AlwaysStoppedAnimation(
                                        Color(0xFF22C55E)),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'صحة القلعة: ${_castleHp.round()} / ${_castleMaxHp.round()}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Active Tactical Ability Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _abilityBtn(
                          label: _volleyCooldown > 0
                              ? 'وابل النار (${_volleyCooldown.ceil()}ث)'
                              : 'وابل النار!',
                          icon: Icons.local_fire_department_rounded,
                          color: const Color(0xFFFF6D00),
                          ready: _volleyCooldown <= 0,
                          onTap: _triggerVolley,
                        ),
                        const SizedBox(width: 12),
                        _abilityBtn(
                          label: _repairCooldown > 0
                              ? 'إصلاح (${_repairCooldown.ceil()}ث)'
                              : 'إصلاح السور',
                          icon: Icons.build_circle_rounded,
                          color: const Color(0xFF22C55E),
                          ready: _repairCooldown <= 0,
                          onTap: _triggerRepair,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            // Victory / Defeat Modal
            if (_battleEnded)
              Container(
                color: Colors.black.withValues(alpha: 0.8),
                alignment: Alignment.center,
                child: Container(
                  width: 310,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111C33),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _victory
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFEF4444),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _victory
                            ? Icons.emoji_events_rounded
                            : Icons.shield_outlined,
                        color: _victory
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFFEF4444),
                        size: 56,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _victory ? 'نصر عظيم!' : 'تعرّضت القلعة للهزيمة',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _victory
                            ? 'دحرت الموجة #${widget.wave} وربحت +$_earnedCoins ذهب!'
                            : 'طوّر الأسوار والرماة أو العب لغز المكعبات لجمع الذهب ثم عد أقوى!',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFBBF24),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.castle_rounded),
                          label: const Text('العودة إلى القلعة',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _abilityBtn({
    required String label,
    required IconData icon,
    required Color color,
    required bool ready,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor:
            ready ? color : const Color(0xFF1E293B).withValues(alpha: 0.85),
        foregroundColor: ready ? Colors.white : Colors.white54,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: ready ? onTap : null,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _BattlefieldPainter extends CustomPainter {
  final int castleLevel;
  final KingdomDef kingdom;
  final double time;
  final int defenderCount;
  final bool castleFlash;
  final List<BattleEnemy> enemies;
  final List<BattleProjectile> projectiles;

  _BattlefieldPainter({
    required this.castleLevel,
    required this.kingdom,
    required this.time,
    required this.defenderCount,
    required this.castleFlash,
    required this.enemies,
    required this.projectiles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw evolving Castle at top-center
    canvas.save();
    canvas.translate(size.width * 0.1, size.height * 0.08);
    CastlePainter(
      castleLevel: castleLevel,
      kingdom: kingdom,
      animTime: time,
      defenderCount: defenderCount,
      damageFlash: castleFlash,
    ).paint(canvas, Size(size.width * 0.8, size.height * 0.25));
    canvas.restore();

    // Draw enemies approaching
    for (final e in enemies) {
      final px = e.x * size.width;
      final py = e.y * size.height;
      final bob = math.sin(time * 9 + px) * 2.5;

      // Ground shadow
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(px, py + e.radius * 0.85),
            width: e.radius * 1.8,
            height: e.radius * 0.5),
        Paint()..color = Colors.black45,
      );

      // Enemy body
      final bodyPaint =
          Paint()..color = e.hitFlash > 0 ? Colors.white : e.color;
      canvas.drawCircle(Offset(px, py + bob), e.radius, bodyPaint);
      canvas.drawCircle(
        Offset(px, py + bob),
        e.radius,
        Paint()
          ..color = e.type == BattleEnemyType.boss
              ? const Color(0xFFFBBF24)
              : Colors.black54
          ..style = PaintingStyle.stroke
          ..strokeWidth = e.type == BattleEnemyType.boss ? 3 : 1.5,
      );

      // HP Bar
      final bw = e.radius * 2.2;
      final bx = px - bw / 2;
      final by = py - e.radius - 10;
      canvas.drawRect(Rect.fromLTWH(bx, by, bw, 4), Paint()..color = Colors.black87);
      canvas.drawRect(
        Rect.fromLTWH(bx, by, bw * (e.hp / e.maxHp).clamp(0.0, 1.0), 4),
        Paint()..color = const Color(0xFF22C55E),
      );
    }

    // Draw flying arrows / fireballs
    for (final p in projectiles) {
      final cx = (p.x + (p.targetX - p.x) * p.progress) * size.width;
      final cy = (p.y + (p.targetY - p.y) * p.progress) * size.height -
          math.sin(p.progress * math.pi) * 28;
      if (p.isFire) {
        canvas.drawCircle(
          Offset(cx, cy),
          8,
          Paint()
            ..color = const Color(0xFFFF6D00).withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawCircle(Offset(cx, cy), p.isFire ? 4.5 : 3.2, Paint()..color = p.color);
    }
  }

  @override
  bool shouldRepaint(covariant _BattlefieldPainter oldDelegate) => true;
}
