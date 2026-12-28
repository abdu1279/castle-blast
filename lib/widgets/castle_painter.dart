import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/castle_models.dart';

class CastlePainter extends CustomPainter {
  final int castleLevel;
  final ArenaKingdomDef kingdom;
  final double animTime;
  final int defenderCount;
  final bool damageFlash;

  const CastlePainter({
    required this.castleLevel,
    required this.kingdom,
    required this.animTime,
    this.defenderCount = 2,
    this.damageFlash = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final baseY = h * 0.88;

    // Tier 1: lvl 1-4 (wood), Tier 2: 5-9 (stone), Tier 3: 10-19 (fortified),
    // Tier 4: 20-29 (citadel), Tier 5: 30+ (grand golden fortress)
    final tier = castleLevel >= 30
        ? 5
        : (castleLevel >= 20
            ? 4
            : (castleLevel >= 10 ? 3 : (castleLevel >= 5 ? 2 : 1)));

    final wallColor = damageFlash
        ? const Color(0xFFFF6B6B)
        : (tier == 1 ? const Color(0xFF8B5E3C) : kingdom.stoneColor);
    final wallDark = Color.lerp(wallColor, Colors.black, 0.28)!;
    final roofColor = tier >= 5 ? const Color(0xFFF59E0B) : kingdom.roofColor;
    final goldTrim = const Color(0xFFFBBF24);

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY + 6), width: w * 0.82, height: 22),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    // Tier 3+: Central Keep behind the main wall
    if (tier >= 3) {
      final keepW = w * (tier >= 5 ? 0.36 : 0.30);
      final keepH = h * (tier >= 5 ? 0.46 : 0.36);
      final keepRect =
          Rect.fromLTWH(cx - keepW / 2, baseY - keepH - h * 0.16, keepW, keepH);
      canvas.drawRRect(
          RRect.fromRectAndRadius(keepRect, const Radius.circular(6)),
          Paint()..color = wallDark);
      // Spire roof
      final spirePath = Path()
        ..moveTo(keepRect.left - 8, keepRect.top + 4)
        ..lineTo(cx, keepRect.top - h * (tier >= 5 ? 0.20 : 0.14))
        ..lineTo(keepRect.right + 8, keepRect.top + 4)
        ..close();
      canvas.drawPath(spirePath, Paint()..color = roofColor);

      // Animated waving central flag
      _drawWavingFlag(
        canvas,
        Offset(cx, keepRect.top - h * (tier >= 5 ? 0.20 : 0.14)),
        tier >= 5 ? goldTrim : kingdom.bannerColor,
        28,
      );

      // Glowing golden window
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx, keepRect.top + keepH * 0.32),
                width: 14,
                height: 22),
            const Radius.circular(7)),
        Paint()..color = const Color(0xFFFDE047),
      );
    }

    // Tier 4+: Outer Flanking Bastion Towers
    if (tier >= 4) {
      _drawTower(canvas, cx - w * 0.37, baseY, 34, h * 0.44, wallDark, roofColor,
          kingdom.bannerColor, tier >= 5, true);
      _drawTower(canvas, cx + w * 0.37, baseY, 34, h * 0.44, wallDark, roofColor,
          kingdom.bannerColor, tier >= 5, true);
    }

    // Main Wall Body
    final mainW = w * (tier == 1 ? 0.56 : 0.66);
    final mainH = h * (tier == 1 ? 0.26 : 0.31);
    final wallRect = Rect.fromLTWH(cx - mainW / 2, baseY - mainH, mainW, mainH);

    canvas.drawRRect(
      RRect.fromRectAndRadius(wallRect, const Radius.circular(5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wallColor, wallDark],
        ).createShader(wallRect),
    );

    // Battlements / Crenellations along top of wall
    final crenelCount = tier == 1 ? 7 : 9;
    final cw = mainW / (crenelCount * 2 - 1);
    for (int i = 0; i < crenelCount; i++) {
      canvas.drawRect(
        Rect.fromLTWH(wallRect.left + i * cw * 2, wallRect.top - 10, cw, 11),
        Paint()..color = wallColor,
      );
    }

    // Gold trim bar for Tier 4+
    if (tier >= 4) {
      canvas.drawRect(
        Rect.fromLTWH(wallRect.left, wallRect.top + 6, mainW, 4),
        Paint()..color = goldTrim,
      );
    }

    // Left & Right Main Towers (Tier 2+)
    if (tier >= 2) {
      _drawTower(canvas, wallRect.left + 8, baseY, 42, h * 0.42, wallColor,
          roofColor, kingdom.bannerColor, tier >= 4, true);
      _drawTower(canvas, wallRect.right - 8, baseY, 42, h * 0.42, wallColor,
          roofColor, kingdom.bannerColor, tier >= 4, true);
    } else {
      // Single starter wooden watchtower
      _drawTower(canvas, cx, baseY - mainH + 14, 34, h * 0.24, wallColor,
          roofColor, kingdom.bannerColor, false, true);
    }

    // Arched Medieval Gate
    final gateW = mainW * 0.24;
    final gateH = mainH * 0.64;
    final gateRect = Rect.fromLTWH(cx - gateW / 2, baseY - gateH, gateW, gateH);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        gateRect,
        topLeft: Radius.circular(gateW / 2),
        topRight: Radius.circular(gateW / 2),
      ),
      Paint()..color = tier >= 3 ? const Color(0xFF1E293B) : const Color(0xFF4A2E1B),
    );
    // Gate iron bars / wood planks
    final barPaint = Paint()
      ..color = tier >= 3 ? const Color(0xFF94A3B8) : const Color(0xFF2B180C)
      ..strokeWidth = 2;
    for (int i = 1; i <= 3; i++) {
      final bx = gateRect.left + gateW * (i / 4);
      canvas.drawLine(Offset(bx, gateRect.top + 6), Offset(bx, gateRect.bottom), barPaint);
    }
    if (tier >= 3) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          gateRect,
          topLeft: Radius.circular(gateW / 2),
          topRight: Radius.circular(gateW / 2),
        ),
        Paint()
          ..color = goldTrim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // Flickering Warm Torches flanking the gate
    _drawTorch(canvas, Offset(gateRect.left - 14, baseY - gateH * 0.65));
    _drawTorch(canvas, Offset(gateRect.right + 14, baseY - gateH * 0.65));

    // Visible Archers/Guards on the ramparts
    final shownDefenders = defenderCount.clamp(1, 6);
    for (int i = 0; i < shownDefenders; i++) {
      final frac = (i + 1) / (shownDefenders + 1);
      final dx = wallRect.left + mainW * frac;
      final bob = math.sin(animTime * 4 + i * 1.4) * 1.5;
      final dy = wallRect.top - 12 + bob;
      // Guard helm + cloak
      canvas.drawCircle(Offset(dx, dy - 7), 4.5, Paint()..color = const Color(0xFFE2E8F0));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(dx, dy + 1), width: 8, height: 10),
            const Radius.circular(3)),
        Paint()..color = kingdom.bannerColor,
      );
    }
  }

  void _drawTower(Canvas canvas, double centerX, double baseY, double tw, double th,
      Color bodyColor, Color roofColor, Color flagColor, bool goldTrim, bool hasFlag) {
    final r = Rect.fromLTWH(centerX - tw / 2, baseY - th, tw, th);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(4)),
      Paint()..color = bodyColor,
    );
    // Roof cone
    final roof = Path()
      ..moveTo(r.left - 6, r.top + 2)
      ..lineTo(centerX, r.top - 26)
      ..lineTo(r.right + 6, r.top + 2)
      ..close();
    canvas.drawPath(roof, Paint()..color = roofColor);

    if (goldTrim) {
      canvas.drawRect(
        Rect.fromLTWH(r.left, r.top + 4, tw, 3.5),
        Paint()..color = const Color(0xFFFBBF24),
      );
    }
    // Warm lit window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(centerX, r.top + th * 0.34), width: 9, height: 15),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFFFDE047),
    );
    if (hasFlag) {
      _drawWavingFlag(canvas, Offset(centerX, r.top - 26), flagColor, 18);
    }
  }

  void _drawWavingFlag(Canvas canvas, Offset poleBase, Color color, double flagW) {
    final poleTop = Offset(poleBase.dx, poleBase.dy - 18);
    canvas.drawLine(
      poleBase,
      poleTop,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 2,
    );
    final wave = math.sin(animTime * 5.2 + poleBase.dx * 0.05) * 4.0;
    final path = Path()
      ..moveTo(poleTop.dx, poleTop.dy)
      ..quadraticBezierTo(
          poleTop.dx + flagW * 0.5, poleTop.dy + wave, poleTop.dx + flagW, poleTop.dy + 3 - wave * 0.5)
      ..lineTo(poleTop.dx + flagW * 0.85, poleTop.dy + 7)
      ..lineTo(poleTop.dx + flagW, poleTop.dy + 11 - wave * 0.5)
      ..quadraticBezierTo(
          poleTop.dx + flagW * 0.5, poleTop.dy + 11 + wave, poleTop.dx, poleTop.dy + 10)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawTorch(Canvas canvas, Offset pos) {
    final flick = math.sin(animTime * 16 + pos.dx) * 2.0;
    canvas.drawCircle(
      pos,
      11 + flick * 0.5,
      Paint()
        ..color = const Color(0xFFFF9800).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(pos, 4.5, Paint()..color = const Color(0xFFFF6D00));
    canvas.drawCircle(Offset(pos.dx, pos.dy - 1), 2.3, Paint()..color = const Color(0xFFFFF176));
  }

  @override
  bool shouldRepaint(covariant CastlePainter oldDelegate) => true;
}
