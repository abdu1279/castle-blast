import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/arena_battle_engine.dart';
import '../models/castle_models.dart';

class ArenaRenderer extends CustomPainter {
  final ArenaBattleEngine engine;
  final BattleCardDef? selectedCard;
  final Offset? dragNormalizedPos;

  ArenaRenderer({
    required this.engine,
    this.selectedCard,
    this.dragNormalizedPos,
  }) : super(repaint: engine);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Camera micro-shake on tower destruction or meteor spells
    canvas.save();
    if (engine.shakeTimer > 0) {
      final rng = math.Random((engine.worldTime * 1000).toInt());
      canvas.translate(
        (rng.nextDouble() - 0.5) * 10,
        (rng.nextDouble() - 0.5) * 10,
      );
    }

    // 1. Deployment Zone Highlight when player selects/drags a card
    if (selectedCard != null) {
      final isSpell = selectedCard!.isSpell;
      if (!isSpell) {
        final enemyLeftAlive =
            engine.towers.firstWhere((t) => t.id == 'e_left').alive;
        final enemyRightAlive =
            engine.towers.firstWhere((t) => t.id == 'e_right').alive;
        final zonePaint = Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.16);
        final borderPaint = Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;

        final mainZone = Rect.fromLTWH(w * 0.08, h * 0.54, w * 0.84, h * 0.32);
        canvas.drawRRect(
            RRect.fromRectAndRadius(mainZone, const Radius.circular(12)),
            zonePaint);
        canvas.drawRRect(
            RRect.fromRectAndRadius(mainZone, const Radius.circular(12)),
            borderPaint);

        if (!enemyLeftAlive) {
          final r = Rect.fromLTWH(w * 0.08, h * 0.32, w * 0.42, h * 0.20);
          canvas.drawRect(r, zonePaint);
          canvas.drawRect(r, borderPaint);
        }
        if (!enemyRightAlive) {
          final r = Rect.fromLTWH(w * 0.50, h * 0.32, w * 0.42, h * 0.20);
          canvas.drawRect(r, zonePaint);
          canvas.drawRect(r, borderPaint);
        }
      }

      // Live drop reticle under finger
      if (dragNormalizedPos != null) {
        final ok = engine.canDeployPlayerCard(
            selectedCard!, dragNormalizedPos!.dx, dragNormalizedPos!.dy);
        final cx = dragNormalizedPos!.dx * w;
        final cy = dragNormalizedPos!.dy * h;
        final rad = isSpell ? selectedCard!.attackRange * w : 26.0;
        final c = ok ? const Color(0xFF4ADE80) : const Color(0xFFEF4444);
        canvas.drawCircle(
            Offset(cx, cy), rad, Paint()..color = c.withValues(alpha: 0.22));
        canvas.drawCircle(
          Offset(cx, cy),
          rad,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }

    // 2. Ground Spell / Explosion Aura Effects
    for (final ef in engine.effects) {
      final t = 1.0 - (ef.life / ef.maxLife).clamp(0.0, 1.0);
      final cx = ef.x * w;
      final cy = ef.y * h;
      final r = ef.maxRadius * w * (0.45 + 0.55 * t);
      final alpha = (1.0 - t).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              ef.color.withValues(alpha: alpha * 0.45),
              ef.color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = ef.color.withValues(alpha: alpha * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // 3. Detailed 3D-Style Castles & Defensive Towers
    for (final t in engine.towers) {
      _drawTower(canvas, size, t);
    }

    // 4. Depth-Sorted Animated Fantasy Troops (sorted by Y for proper 3D overlap!)
    final sortedUnits = [...engine.units]..sort((a, b) => a.y.compareTo(b.y));
    for (final u in sortedUnits) {
      _drawUnit(canvas, size, u);
    }

    // 5. Flying Arrows & Fireballs
    for (final p in engine.projectiles) {
      final px = (p.startX + (p.targetX - p.startX) * p.progress) * w;
      final py = (p.startY + (p.targetY - p.startY) * p.progress) * h -
          math.sin(p.progress * math.pi) * 26;
      if (p.isFireball) {
        canvas.drawCircle(
          Offset(px, py),
          11,
          Paint()
            ..color = const Color(0xFFFF6D00).withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawCircle(Offset(px, py), 6, Paint()..color = const Color(0xFFFFD54F));
      } else {
        canvas.drawCircle(
          Offset(px, py),
          5.5,
          Paint()..color = p.color.withValues(alpha: 0.45),
        );
        canvas.drawCircle(Offset(px, py), 3.4, Paint()..color = Colors.white);
      }
    }

    // 6. Battle Sparks & Smoke Particles
    for (final pt in engine.particles) {
      final a = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x * w, pt.y * h),
        pt.size,
        Paint()..color = pt.color.withValues(alpha: a),
      );
    }

    // 7. Floating Damage / Heal Numbers
    for (final fd in engine.floatingDmgs) {
      final tp = TextPainter(
        text: TextSpan(
          text: fd.text,
          style: TextStyle(
            color: fd.color.withValues(alpha: (fd.life / 0.9).clamp(0.0, 1.0)),
            fontSize: 13,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(fd.x * w - tp.width / 2, fd.y * h));
    }

    canvas.restore();
  }

  void _drawTower(Canvas canvas, Size size, ArenaTower t) {
    final cx = t.x * size.width;
    final cy = t.y * size.height;
    final tw = t.isMainCastle ? 62.0 : 44.0;
    final th = t.isMainCastle ? 66.0 : 48.0;
    final isPlayer = t.team == Team.player;
    final teamColor =
        isPlayer ? const Color(0xFF2563EB) : const Color(0xFFDC2626);
    final gold = const Color(0xFFFBBF24);

    if (!t.alive) {
      // Crumbled stone ruins
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: tw * 0.95, height: th * 0.55),
        Paint()..color = const Color(0xFF334155).withValues(alpha: 0.85),
      );
      canvas.drawCircle(
          Offset(cx - 10, cy + 4), 8, Paint()..color = const Color(0xFF475569));
      canvas.drawCircle(
          Offset(cx + 12, cy - 3), 7, Paint()..color = const Color(0xFF64748B));
      return;
    }

    // Soft cast shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy + th * 0.36), width: tw * 1.15, height: 18),
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );

    // 3D Stone Tower Base
    final baseRect =
        Rect.fromCenter(center: Offset(cx, cy), width: tw, height: th);
    final stoneTop = t.hitFlash > 0
        ? Colors.white
        : (isPlayer ? const Color(0xFFCBD5E1) : const Color(0xFF94A3B8));
    final stoneBot = t.hitFlash > 0
        ? Colors.white70
        : const Color(0xFF475569);

    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(10)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [stoneTop, stoneBot],
        ).createShader(baseRect),
    );

    // Team-colored roof battlements & gold crown emblem
    final roofRect = Rect.fromCenter(
        center: Offset(cx, cy - th * 0.22), width: tw * 0.84, height: th * 0.42);
    canvas.drawRRect(
      RRect.fromRectAndRadius(roofRect, const Radius.circular(7)),
      Paint()..color = teamColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(roofRect, const Radius.circular(7)),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = t.isMainCastle ? 2.6 : 1.8,
    );

    // Crown / Shield crest in center
    canvas.drawCircle(
      Offset(cx, cy - th * 0.22),
      t.isMainCastle ? 9 : 6,
      Paint()..color = gold,
    );

    // Health Bar above tower
    final bw = tw * 1.12;
    final bx = cx - bw / 2;
    final by = cy - th * 0.68;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(bx - 1, by - 1, bw + 2, 9), const Radius.circular(4)),
      Paint()..color = Colors.black87,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, by, bw * (t.hp / t.maxHp).clamp(0.0, 1.0), 7),
          const Radius.circular(3)),
      Paint()..color = isPlayer ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
    );
  }

  void _drawUnit(Canvas canvas, Size size, ArenaUnit u) {
    final cx = u.x * size.width;
    final cy = u.y * size.height;
    final isPlayer = u.team == Team.player;
    final teamRing =
        isPlayer ? const Color(0xFF38BDF8) : const Color(0xFFEF4444);

    final isTank = u.card.type == CardType.siegeTank;
    final isHero = u.card.type == CardType.hero;
    final rad = isTank ? 21.0 : (isHero ? 18.0 : 13.5);
    final bob = math.sin(u.walkPhase) * 2.6;
    final lunge = u.attackAnim > 0 ? u.facingY * 6.0 : 0.0;

    // Ground shadow + Team allegiance ring
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy + rad * 0.62), width: rad * 2.1, height: rad * 0.8),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy + rad * 0.52), width: rad * 2.0, height: rad * 0.72),
      Paint()
        ..color = u.healFlash > 0 ? const Color(0xFF4ADE80) : teamRing
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final bodyCenter = Offset(cx, cy + bob + lunge);

    // Armored Body / Cloak
    final bodyColor = u.hitFlash > 0
        ? Colors.white
        : (isTank ? const Color(0xFF78716C) : u.card.accentColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: bodyCenter, width: rad * 1.45, height: rad * 1.35),
          Radius.circular(rad * 0.55)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(bodyColor, Colors.white, 0.25)!,
            bodyColor,
            Color.lerp(bodyColor, Colors.black, 0.3)!,
          ],
        ).createShader(Rect.fromCircle(center: bodyCenter, radius: rad)),
    );

    // Helmet / Head + Golden Crown for Hero / Molten Rune for Golem
    final headPos = Offset(cx, bodyCenter.dy - rad * 0.52);
    canvas.drawCircle(
      headPos,
      rad * 0.55,
      Paint()..color = isTank ? const Color(0xFF57534E) : const Color(0xFFE2E8F0),
    );
    if (isHero) {
      canvas.drawCircle(
          Offset(headPos.dx, headPos.dy - 5), 5.5, Paint()..color = const Color(0xFFFBBF24));
    } else if (isTank) {
      // Glowing molten amber core
      canvas.drawCircle(bodyCenter, 5.5, Paint()..color = const Color(0xFFF59E0B));
    }

    // Weapon swing arc when attacking
    if (u.attackAnim > 0 && u.card.type != CardType.rangedTroop) {
      canvas.drawArc(
        Rect.fromCircle(center: bodyCenter, radius: rad * 1.45),
        u.facingY < 0 ? -2.4 : 0.7,
        1.6,
        false,
        Paint()
          ..color = const Color(0xFFFDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }

    // Crisp HP bar
    final bw = rad * 2.2;
    final bx = cx - bw / 2;
    final by = headPos.dy - rad * 0.95;
    canvas.drawRect(Rect.fromLTWH(bx, by, bw, 4), Paint()..color = Colors.black87);
    canvas.drawRect(
      Rect.fromLTWH(bx, by, bw * (u.hp / u.maxHp).clamp(0.0, 1.0), 4),
      Paint()..color = isPlayer ? const Color(0xFF4ADE80) : const Color(0xFFF87171),
    );
  }

  @override
  bool shouldRepaint(covariant ArenaRenderer oldDelegate) => true;
}
