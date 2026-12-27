import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum UpgradeCategory { defense, attack }

enum CardRarity { common, rare, epic, legendary }

class KingdomDef {
  final int id; // 1..6
  final String nameAr;
  final String subtitleAr;
  final String bgAsset;
  final int requiredCastleLevel;
  final int requiredWave;
  final Color stoneColor;
  final Color roofColor;
  final Color accentColor;
  final Color bannerColor;

  const KingdomDef({
    required this.id,
    required this.nameAr,
    required this.subtitleAr,
    required this.bgAsset,
    required this.requiredCastleLevel,
    required this.requiredWave,
    required this.stoneColor,
    required this.roofColor,
    required this.accentColor,
    required this.bannerColor,
  });
}

const List<KingdomDef> kKingdoms = [
  KingdomDef(
    id: 1,
    nameAr: 'المملكة الخضراء',
    subtitleAr: 'سهول خضراء وقلعة البداية',
    bgAsset: 'assets/images/kingdom_1.jpg',
    requiredCastleLevel: 1,
    requiredWave: 1,
    stoneColor: Color(0xFF9E9A8E),
    roofColor: Color(0xFF1E4E8C),
    accentColor: Color(0xFF22C55E),
    bannerColor: Color(0xFF2563EB),
  ),
  KingdomDef(
    id: 2,
    nameAr: 'المملكة المتجمدة',
    subtitleAr: 'أسوار ثلجية وأبراج جليدية',
    bgAsset: 'assets/images/kingdom_2.jpg',
    requiredCastleLevel: 5,
    requiredWave: 4,
    stoneColor: Color(0xFFB8CCE0),
    roofColor: Color(0xFF0EA5E9),
    accentColor: Color(0xFF38BDF8),
    bannerColor: Color(0xFF0284C7),
  ),
  KingdomDef(
    id: 3,
    nameAr: 'مملكة الصحراء',
    subtitleAr: 'حصون حجرية رملية تحت الشمس',
    bgAsset: 'assets/images/kingdom_3.jpg',
    requiredCastleLevel: 10,
    requiredWave: 8,
    stoneColor: Color(0xFFD6B278),
    roofColor: Color(0xFFC2410C),
    accentColor: Color(0xFFF59E0B),
    bannerColor: Color(0xFFEA580C),
  ),
  KingdomDef(
    id: 4,
    nameAr: 'مملكة الظلام',
    subtitleAr: 'قلعة بركانية مظلمة ومشاعل ملتهبة',
    bgAsset: 'assets/images/kingdom_4.jpg',
    requiredCastleLevel: 16,
    requiredWave: 13,
    stoneColor: Color(0xFF4B4756),
    roofColor: Color(0xFF991B1B),
    accentColor: Color(0xFFEF4444),
    bannerColor: Color(0xFFDC2626),
  ),
  KingdomDef(
    id: 5,
    nameAr: 'المملكة الملكية',
    subtitleAr: 'قصر رخامي عظيم بزخارف ذهبية',
    bgAsset: 'assets/images/kingdom_5.jpg',
    requiredCastleLevel: 24,
    requiredWave: 18,
    stoneColor: Color(0xFFE5DFD3),
    roofColor: Color(0xFFD97706),
    accentColor: Color(0xFFFBBF24),
    bannerColor: Color(0xFF1D4ED8),
  ),
  KingdomDef(
    id: 6,
    nameAr: 'المملكة القديمة',
    subtitleAr: 'آثار أسطورية وطاقة غامضة',
    bgAsset: 'assets/images/kingdom_6.jpg',
    requiredCastleLevel: 32,
    requiredWave: 24,
    stoneColor: Color(0xFF6B857B),
    roofColor: Color(0xFF0F766E),
    accentColor: Color(0xFF14B8A6),
    bannerColor: Color(0xFF10B981),
  ),
];

class UpgradeDef {
  final String id;
  final String nameAr;
  final String descAr;
  final UpgradeCategory category;
  final IconData icon;
  final int maxLevel;
  final int baseCost;
  final double costGrowth;
  final double baseValue;
  final double perLevel;
  final String unitAr;

  const UpgradeDef({
    required this.id,
    required this.nameAr,
    required this.descAr,
    required this.category,
    required this.icon,
    required this.maxLevel,
    required this.baseCost,
    required this.costGrowth,
    required this.baseValue,
    required this.perLevel,
    required this.unitAr,
  });

  int costForLevel(int currentLevel) {
    return (baseCost * math.pow(costGrowth, currentLevel)).round();
  }

  double valueAt(int level) => baseValue + perLevel * level;
}

const List<UpgradeDef> kUpgrades = [
  // Defense Upgrades
  UpgradeDef(
    id: 'wall_hp',
    nameAr: 'متانة الأسوار',
    descAr: 'ترفع نقاط صحة أسوار القلعة وتطوّر شكلها الحجري',
    category: UpgradeCategory.defense,
    icon: Icons.fort,
    maxLevel: 35,
    baseCost: 80,
    costGrowth: 1.28,
    baseValue: 350,
    perLevel: 85,
    unitAr: 'صحة',
  ),
  UpgradeDef(
    id: 'tower_hp',
    nameAr: 'تحصين الأبراج',
    descAr: 'تعزّز صلابة أبراج المراقبة والدفاع',
    category: UpgradeCategory.defense,
    icon: Icons.castle,
    maxLevel: 30,
    baseCost: 110,
    costGrowth: 1.30,
    baseValue: 120,
    perLevel: 45,
    unitAr: 'درع',
  ),
  UpgradeDef(
    id: 'armor_def',
    nameAr: 'قوة الدفاع',
    descAr: 'تقلّل ضرر الأعداء على البوابة والأسوار',
    category: UpgradeCategory.defense,
    icon: Icons.shield,
    maxLevel: 25,
    baseCost: 130,
    costGrowth: 1.32,
    baseValue: 5,
    perLevel: 2.2,
    unitAr: '%',
  ),
  UpgradeDef(
    id: 'repair_rate',
    nameAr: 'كفاءة الإصلاح',
    descAr: 'تصلح القلعة تلقائيًا أثناء المعارك',
    category: UpgradeCategory.defense,
    icon: Icons.build_circle,
    maxLevel: 25,
    baseCost: 140,
    costGrowth: 1.30,
    baseValue: 2,
    perLevel: 2.5,
    unitAr: '/ث',
  ),
  UpgradeDef(
    id: 'guard_power',
    nameAr: 'قوة الحراس',
    descAr: 'تزيد ضرر الحراس عند اقتراب الأعداء من البوابة',
    category: UpgradeCategory.defense,
    icon: Icons.security,
    maxLevel: 25,
    baseCost: 120,
    costGrowth: 1.29,
    baseValue: 10,
    perLevel: 6,
    unitAr: 'ضرر',
  ),

  // Attack Upgrades
  UpgradeDef(
    id: 'archer_dmg',
    nameAr: 'ضرر الرماة',
    descAr: 'يزيد قوة سهام الرماة فوق أسوار القلعة',
    category: UpgradeCategory.attack,
    icon: Icons.gps_fixed,
    maxLevel: 35,
    baseCost: 90,
    costGrowth: 1.28,
    baseValue: 18,
    perLevel: 7.5,
    unitAr: 'ضرر',
  ),
  UpgradeDef(
    id: 'tower_atk',
    nameAr: 'قوة هجوم الأبراج',
    descAr: 'تطلق الأبراج قذائف ثقيلة ضد المدرّعين وآلات الحصار',
    category: UpgradeCategory.attack,
    icon: Icons.whatshot,
    maxLevel: 30,
    baseCost: 140,
    costGrowth: 1.31,
    baseValue: 26,
    perLevel: 11,
    unitAr: 'ضرر',
  ),
  UpgradeDef(
    id: 'atk_speed',
    nameAr: 'سرعة الهجوم',
    descAr: 'تسرّع وتيرة إطلاق السهام والقذائف',
    category: UpgradeCategory.attack,
    icon: Icons.speed,
    maxLevel: 20,
    baseCost: 160,
    costGrowth: 1.35,
    baseValue: 1.0,
    perLevel: 0.12,
    unitAr: '×',
  ),
  UpgradeDef(
    id: 'defenders_count',
    nameAr: 'عدد المدافعين',
    descAr: 'يضيف المزيد من الرماة والأبراج على القلعة',
    category: UpgradeCategory.attack,
    icon: Icons.groups,
    maxLevel: 10,
    baseCost: 220,
    costGrowth: 1.55,
    baseValue: 2,
    perLevel: 1,
    unitAr: 'حارس',
  ),
  UpgradeDef(
    id: 'volley_power',
    nameAr: 'قدرة وابل النار',
    descAr: 'تقوّي الهجمة الخاصة لوابل السهام النارية أثناء المعركة',
    category: UpgradeCategory.attack,
    icon: Icons.local_fire_department,
    maxLevel: 20,
    baseCost: 180,
    costGrowth: 1.34,
    baseValue: 85,
    perLevel: 32,
    unitAr: 'ضرر',
  ),
];

class IncomeMultiplierTier {
  final int tier;
  final double multiplier;
  final int cost;
  final String labelAr;

  const IncomeMultiplierTier({
    required this.tier,
    required this.multiplier,
    required this.cost,
    required this.labelAr,
  });
}

const List<IncomeMultiplierTier> kMultiplierTiers = [
  IncomeMultiplierTier(tier: 1, multiplier: 1.5, cost: 250, labelAr: '×1.5 دخل دائم'),
  IncomeMultiplierTier(tier: 2, multiplier: 2.0, cost: 650, labelAr: '×2 دخل دائم'),
  IncomeMultiplierTier(tier: 3, multiplier: 3.0, cost: 1600, labelAr: '×3 دخل دائم'),
  IncomeMultiplierTier(tier: 4, multiplier: 5.0, cost: 4200, labelAr: '×5 دخل دائم'),
  IncomeMultiplierTier(tier: 5, multiplier: 10.0, cost: 11000, labelAr: '×10 دخل دائم'),
  IncomeMultiplierTier(tier: 6, multiplier: 15.0, cost: 26000, labelAr: '×15 دخل دائم'),
  IncomeMultiplierTier(tier: 7, multiplier: 25.0, cost: 60000, labelAr: '×25 دخل أسطوري'),
];

class HeroCardDef {
  final String id;
  final String nameAr;
  final String roleAr;
  final String abilityAr;
  final CardRarity rarity;
  final int unlockCost;
  final int baseAtk;
  final int baseDef;
  final Color primaryColor;
  final IconData emblem;
  final String? portraitAsset;

  const HeroCardDef({
    required this.id,
    required this.nameAr,
    required this.roleAr,
    required this.abilityAr,
    required this.rarity,
    required this.unlockCost,
    required this.baseAtk,
    required this.baseDef,
    required this.primaryColor,
    required this.emblem,
    this.portraitAsset,
  });

  int upgradeCost(int currentLevel) =>
      (unlockCost * 0.65 * math.pow(1.42, currentLevel)).round();

  int atkAt(int level) => (baseAtk * (1 + (level - 1) * 0.35)).round();
  int defAt(int level) => (baseDef * (1 + (level - 1) * 0.35)).round();

  String get rarityAr {
    switch (rarity) {
      case CardRarity.common:
        return 'عادي';
      case CardRarity.rare:
        return 'نادر';
      case CardRarity.epic:
        return 'ملحمي';
      case CardRarity.legendary:
        return 'أسطوري';
    }
  }

  Color get rarityColor {
    switch (rarity) {
      case CardRarity.common:
        return const Color(0xFF94A3B8);
      case CardRarity.rare:
        return const Color(0xFF38BDF8);
      case CardRarity.epic:
        return const Color(0xFFC084FC);
      case CardRarity.legendary:
        return const Color(0xFFFBBF24);
    }
  }
}

const List<HeroCardDef> kHeroCards = [
  HeroCardDef(
    id: 'royal_archer',
    nameAr: 'رامي السهام الملكي',
    roleAr: 'هجوم بعيد المدى',
    abilityAr: 'سهام دقيقة تصيب الأعداء السريعين بضرر إضافي +15%',
    rarity: CardRarity.common,
    unlockCost: 0, // Starter unlocked!
    baseAtk: 14,
    baseDef: 5,
    primaryColor: Color(0xFF2563EB),
    emblem: Icons.gps_fixed,
    portraitAsset: 'assets/images/card_archer.jpg',
  ),
  HeroCardDef(
    id: 'castle_knight',
    nameAr: 'فارس القلعة',
    roleAr: 'دفاع متوازن',
    abilityAr: 'يعزّز حراسة البوابة ويقلل ضرر المشاة',
    rarity: CardRarity.common,
    unlockCost: 300,
    baseAtk: 10,
    baseDef: 18,
    primaryColor: Color(0xFF475569),
    emblem: Icons.shield,
  ),
  HeroCardDef(
    id: 'shield_guardian',
    nameAr: 'حارس الدرع',
    roleAr: 'حماية الأسوار',
    abilityAr: 'يزيد صحة الأسوار +120 عند كل مستوى',
    rarity: CardRarity.rare,
    unlockCost: 650,
    baseAtk: 8,
    baseDef: 32,
    primaryColor: Color(0xFF0284C7),
    emblem: Icons.verified_user,
  ),
  HeroCardDef(
    id: 'crossbow_master',
    nameAr: 'سيد القوس والنشاب',
    roleAr: 'اختراق الدروع',
    abilityAr: 'سهام ثقيلة تخترق دروع الجنود المدرّعين',
    rarity: CardRarity.rare,
    unlockCost: 850,
    baseAtk: 28,
    baseDef: 10,
    primaryColor: Color(0xFF0D9488),
    emblem: Icons.my_location,
  ),
  HeroCardDef(
    id: 'fire_mage',
    nameAr: 'ساحر النار',
    roleAr: 'ضرر جماعي',
    abilityAr: 'كرات نارية تحرق موجات الأعداء وتزيد قوة وابل النار',
    rarity: CardRarity.epic,
    unlockCost: 1800,
    baseAtk: 46,
    baseDef: 14,
    primaryColor: Color(0xFF9333EA),
    emblem: Icons.local_fire_department,
  ),
  HeroCardDef(
    id: 'heavy_defender',
    nameAr: 'المدافع الثقيل',
    roleAr: 'حصن متنقل',
    abilityAr: 'يصد ضربات آلات الحصار والزعماء بقوة مضاعفة',
    rarity: CardRarity.epic,
    unlockCost: 2200,
    baseAtk: 22,
    baseDef: 55,
    primaryColor: Color(0xFF7C3AED),
    emblem: Icons.gavel,
  ),
  HeroCardDef(
    id: 'royal_commander',
    nameAr: 'القائد الملكي',
    roleAr: 'دعم وهجوم شامل',
    abilityAr: 'يرفع سرعة وهجوم جميع الأبراج والرماة +20%',
    rarity: CardRarity.legendary,
    unlockCost: 4500,
    baseAtk: 68,
    baseDef: 45,
    primaryColor: Color(0xFFD97706),
    emblem: Icons.military_tech,
  ),
  HeroCardDef(
    id: 'royal_champion',
    nameAr: 'بطل المملكة',
    roleAr: 'قوة أسطورية',
    abilityAr: 'ضربات حاسمة ضد الزعماء وزيادة ذهب المعارك +25%',
    rarity: CardRarity.legendary,
    unlockCost: 6500,
    baseAtk: 95,
    baseDef: 65,
    primaryColor: Color(0xFFEAB308),
    emblem: Icons.emoji_events,
  ),
];

class PlayerProgress {
  final int coins;
  final int gems;
  final int bestPuzzleScore;
  final int totalLinesCleared;
  final int currentWave;
  final int highestWaveCleared;
  final int selectedKingdomId;
  final int multiplierTier; // 0..7
  final Map<String, int> upgradeLevels;
  final Map<String, int> cardLevels; // cardId -> level (>=1 means unlocked)
  final String lastDailyClaimDate; // yyyy-MM-dd
  final int dailyStreak;
  final double sfxVolume;
  final double musicVolume;

  const PlayerProgress({
    this.coins = 250,
    this.gems = 15,
    this.bestPuzzleScore = 0,
    this.totalLinesCleared = 0,
    this.currentWave = 1,
    this.highestWaveCleared = 0,
    this.selectedKingdomId = 1,
    this.multiplierTier = 0,
    this.upgradeLevels = const {},
    this.cardLevels = const {'royal_archer': 1},
    this.lastDailyClaimDate = '',
    this.dailyStreak = 0,
    this.sfxVolume = 0.85,
    this.musicVolume = 0.60,
  });

  int getUpgradeLevel(String id) => upgradeLevels[id] ?? 0;
  int getCardLevel(String id) => cardLevels[id] ?? 0;
  bool isCardUnlocked(String id) => getCardLevel(id) > 0;

  /// Castle visual level grows meaningfully from all upgrades + cards
  int get castleLevel {
    int sum = 0;
    for (final v in upgradeLevels.values) {
      sum += v;
    }
    return 1 + (sum ~/ 2);
  }

  int get playerLevel =>
      1 + (castleLevel ~/ 2) + (highestWaveCleared ~/ 2) + (totalLinesCleared ~/ 15);

  double get incomeMultiplier {
    if (multiplierTier <= 0) return 1.0;
    final idx = (multiplierTier - 1).clamp(0, kMultiplierTiers.length - 1);
    return kMultiplierTiers[idx].multiplier;
  }

  IncomeMultiplierTier? get nextMultiplierTier {
    if (multiplierTier >= kMultiplierTiers.length) return null;
    return kMultiplierTiers[multiplierTier];
  }

  bool isKingdomUnlocked(KingdomDef k) {
    return castleLevel >= k.requiredCastleLevel ||
        highestWaveCleared >= k.requiredWave - 1;
  }

  KingdomDef get currentKingdom =>
      kKingdoms[(selectedKingdomId - 1).clamp(0, kKingdoms.length - 1)];

  // Combat derived stats combining Upgrades + Unlocked Hero Cards
  double get totalCastleMaxHp {
    final wall = kUpgrades.firstWhere((u) => u.id == 'wall_hp');
    final tower = kUpgrades.firstWhere((u) => u.id == 'tower_hp');
    double cardDefBonus = 0;
    for (final c in kHeroCards) {
      final lvl = getCardLevel(c.id);
      if (lvl > 0) cardDefBonus += c.defAt(lvl) * 6.0;
    }
    return wall.valueAt(getUpgradeLevel('wall_hp')) +
        tower.valueAt(getUpgradeLevel('tower_hp')) +
        cardDefBonus;
  }

  double get totalAttackPower {
    final archer = kUpgrades.firstWhere((u) => u.id == 'archer_dmg');
    final tower = kUpgrades.firstWhere((u) => u.id == 'tower_atk');
    double cardAtkBonus = 0;
    for (final c in kHeroCards) {
      final lvl = getCardLevel(c.id);
      if (lvl > 0) cardAtkBonus += c.atkAt(lvl) * 1.1;
    }
    final commanderBoost = isCardUnlocked('royal_commander') ? 1.2 : 1.0;
    return (archer.valueAt(getUpgradeLevel('archer_dmg')) +
            tower.valueAt(getUpgradeLevel('tower_atk')) * 0.65 +
            cardAtkBonus) *
        commanderBoost;
  }

  double get attackSpeedMultiplier {
    final spd = kUpgrades.firstWhere((u) => u.id == 'atk_speed');
    final commanderBoost = isCardUnlocked('royal_commander') ? 1.15 : 1.0;
    return spd.valueAt(getUpgradeLevel('atk_speed')) * commanderBoost;
  }

  int get defenderCount {
    final def = kUpgrades.firstWhere((u) => u.id == 'defenders_count');
    return def.valueAt(getUpgradeLevel('defenders_count')).round();
  }

  double get armorReductionPct {
    final def = kUpgrades.firstWhere((u) => u.id == 'armor_def');
    return def.valueAt(getUpgradeLevel('armor_def')).clamp(0, 65).toDouble();
  }

  double get repairPerSecond {
    final rep = kUpgrades.firstWhere((u) => u.id == 'repair_rate');
    return rep.valueAt(getUpgradeLevel('repair_rate'));
  }

  double get volleyDamage {
    final vol = kUpgrades.firstWhere((u) => u.id == 'volley_power');
    final mageBonus = isCardUnlocked('fire_mage') ? 1.35 : 1.0;
    return vol.valueAt(getUpgradeLevel('volley_power')) * mageBonus;
  }

  PlayerProgress copyWith({
    int? coins,
    int? gems,
    int? bestPuzzleScore,
    int? totalLinesCleared,
    int? currentWave,
    int? highestWaveCleared,
    int? selectedKingdomId,
    int? multiplierTier,
    Map<String, int>? upgradeLevels,
    Map<String, int>? cardLevels,
    String? lastDailyClaimDate,
    int? dailyStreak,
    double? sfxVolume,
    double? musicVolume,
  }) {
    return PlayerProgress(
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      bestPuzzleScore: bestPuzzleScore ?? this.bestPuzzleScore,
      totalLinesCleared: totalLinesCleared ?? this.totalLinesCleared,
      currentWave: currentWave ?? this.currentWave,
      highestWaveCleared: highestWaveCleared ?? this.highestWaveCleared,
      selectedKingdomId: selectedKingdomId ?? this.selectedKingdomId,
      multiplierTier: multiplierTier ?? this.multiplierTier,
      upgradeLevels: upgradeLevels ?? this.upgradeLevels,
      cardLevels: cardLevels ?? this.cardLevels,
      lastDailyClaimDate: lastDailyClaimDate ?? this.lastDailyClaimDate,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      musicVolume: musicVolume ?? this.musicVolume,
    );
  }

  Map<String, dynamic> toJson() => {
        'coins': coins,
        'gems': gems,
        'bestPuzzleScore': bestPuzzleScore,
        'totalLinesCleared': totalLinesCleared,
        'currentWave': currentWave,
        'highestWaveCleared': highestWaveCleared,
        'selectedKingdomId': selectedKingdomId,
        'multiplierTier': multiplierTier,
        'upgradeLevels': upgradeLevels,
        'cardLevels': cardLevels,
        'lastDailyClaimDate': lastDailyClaimDate,
        'dailyStreak': dailyStreak,
        'sfxVolume': sfxVolume,
        'musicVolume': musicVolume,
      };

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final rawUp = (json['upgradeLevels'] as Map?) ?? {};
    final rawCards = (json['cardLevels'] as Map?) ?? {'royal_archer': 1};
    return PlayerProgress(
      coins: (json['coins'] as num? ?? 250).toInt(),
      gems: (json['gems'] as num? ?? 15).toInt(),
      bestPuzzleScore: (json['bestPuzzleScore'] as num? ?? 0).toInt(),
      totalLinesCleared: (json['totalLinesCleared'] as num? ?? 0).toInt(),
      currentWave: (json['currentWave'] as num? ?? 1).toInt().clamp(1, 999),
      highestWaveCleared: (json['highestWaveCleared'] as num? ?? 0).toInt(),
      selectedKingdomId:
          (json['selectedKingdomId'] as num? ?? 1).toInt().clamp(1, 6),
      multiplierTier: (json['multiplierTier'] as num? ?? 0)
          .toInt()
          .clamp(0, kMultiplierTiers.length),
      upgradeLevels: rawUp.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      cardLevels: rawCards.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      lastDailyClaimDate: json['lastDailyClaimDate'] as String? ?? '',
      dailyStreak: (json['dailyStreak'] as num? ?? 0).toInt(),
      sfxVolume: (json['sfxVolume'] as num? ?? 0.85).toDouble().clamp(0, 1),
      musicVolume: (json['musicVolume'] as num? ?? 0.60).toDouble().clamp(0, 1),
    );
  }

  String encode() => jsonEncode(toJson());
  static PlayerProgress decode(String raw) =>
      PlayerProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
