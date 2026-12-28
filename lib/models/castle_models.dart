import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CardRarity { common, rare, epic, legendary }

enum CardType { meleeTroop, rangedTroop, siegeTank, hero, spellDamage, spellHeal }

enum ChestRarity { wooden, silver, golden, royal }

enum UpgradeCategory { castle, combat }

class ArenaKingdomDef {
  final int id; // 1..6
  final String nameAr;
  final String subtitleAr;
  final String bgAsset; // Lobby backdrop
  final String arenaMapAsset; // 3D top-down battle map
  final int requiredTrophies;
  final Color stoneColor;
  final Color roofColor;
  final Color accentColor;
  final Color bannerColor;

  const ArenaKingdomDef({
    required this.id,
    required this.nameAr,
    required this.subtitleAr,
    required this.bgAsset,
    required this.arenaMapAsset,
    required this.requiredTrophies,
    required this.stoneColor,
    required this.roofColor,
    required this.accentColor,
    required this.bannerColor,
  });
}

const List<ArenaKingdomDef> kKingdoms = [
  ArenaKingdomDef(
    id: 1,
    nameAr: 'الوادي الأخضر',
    subtitleAr: 'ساحة المبتدئين — الجسران الحجريان',
    bgAsset: 'assets/images/kingdom_1.jpg',
    arenaMapAsset: 'assets/images/arena_green.jpg',
    requiredTrophies: 0,
    stoneColor: Color(0xFF9E9A8E),
    roofColor: Color(0xFF1E4E8C),
    accentColor: Color(0xFF22C55E),
    bannerColor: Color(0xFF2563EB),
  ),
  ArenaKingdomDef(
    id: 2,
    nameAr: 'المملكة المتجمدة',
    subtitleAr: 'نهر الجليد المتوهج والأبراج الثلجية',
    bgAsset: 'assets/images/kingdom_2.jpg',
    arenaMapAsset: 'assets/images/arena_frozen.jpg',
    requiredTrophies: 120,
    stoneColor: Color(0xFFB8CCE0),
    roofColor: Color(0xFF0EA5E9),
    accentColor: Color(0xFF38BDF8),
    bannerColor: Color(0xFF0284C7),
  ),
  ArenaKingdomDef(
    id: 3,
    nameAr: 'حصن الصحراء',
    subtitleAr: 'رمال ذهبية وأسوار صخرية قديمة',
    bgAsset: 'assets/images/kingdom_3.jpg',
    arenaMapAsset: 'assets/images/arena_green.jpg',
    requiredTrophies: 280,
    stoneColor: Color(0xFFD6B278),
    roofColor: Color(0xFFC2410C),
    accentColor: Color(0xFFF59E0B),
    bannerColor: Color(0xFFEA580C),
  ),
  ArenaKingdomDef(
    id: 4,
    nameAr: 'قلعة البركان المظلم',
    subtitleAr: 'نهر الحمم المنصهرة وجسور الأوبسيديان',
    bgAsset: 'assets/images/kingdom_4.jpg',
    arenaMapAsset: 'assets/images/arena_dark.jpg',
    requiredTrophies: 480,
    stoneColor: Color(0xFF4B4756),
    roofColor: Color(0xFF991B1B),
    accentColor: Color(0xFFEF4444),
    bannerColor: Color(0xFFDC2626),
  ),
  ArenaKingdomDef(
    id: 5,
    nameAr: 'الساحة الملكية الذهبية',
    subtitleAr: 'قصر الأبطال وميدان الملوك',
    bgAsset: 'assets/images/kingdom_5.jpg',
    arenaMapAsset: 'assets/images/arena_frozen.jpg',
    requiredTrophies: 750,
    stoneColor: Color(0xFFE5DFD3),
    roofColor: Color(0xFFD97706),
    accentColor: Color(0xFFFBBF24),
    bannerColor: Color(0xFF1D4ED8),
  ),
  ArenaKingdomDef(
    id: 6,
    nameAr: 'معبد الأساطير القديم',
    subtitleAr: 'أرض القادة الأسطوريين والطاقة الخالدة',
    bgAsset: 'assets/images/kingdom_6.jpg',
    arenaMapAsset: 'assets/images/arena_dark.jpg',
    requiredTrophies: 1100,
    stoneColor: Color(0xFF6B857B),
    roofColor: Color(0xFF0F766E),
    accentColor: Color(0xFF14B8A6),
    bannerColor: Color(0xFF10B981),
  ),
];

class BattleCardDef {
  final String id;
  final String nameAr;
  final String roleAr;
  final String abilityAr;
  final CardRarity rarity;
  final CardType type;
  final int elixirCost;
  final int spawnCount;
  final double baseHp;
  final double baseDamage;
  final double moveSpeed; // normalized arena units/sec
  final double attackRange; // normalized arena units
  final double attackInterval; // seconds
  final bool splashDamage;
  final bool targetsBuildingsOnly;
  final int unlockCost;
  final String portraitAsset;
  final Color accentColor;

  const BattleCardDef({
    required this.id,
    required this.nameAr,
    required this.roleAr,
    required this.abilityAr,
    required this.rarity,
    required this.type,
    required this.elixirCost,
    this.spawnCount = 1,
    required this.baseHp,
    required this.baseDamage,
    required this.moveSpeed,
    required this.attackRange,
    required this.attackInterval,
    this.splashDamage = false,
    this.targetsBuildingsOnly = false,
    required this.unlockCost,
    required this.portraitAsset,
    required this.accentColor,
  });

  bool get isSpell =>
      type == CardType.spellDamage || type == CardType.spellHeal;

  double hpAt(int level) => baseHp * (1.0 + (level - 1) * 0.14);
  double damageAt(int level) => baseDamage * (1.0 + (level - 1) * 0.14);

  int copiesNeededForNext(int level) => 2 + level * 2;
  int goldNeededForNext(int level) => (120 * math.pow(1.48, level - 1)).round();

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

const List<BattleCardDef> kBattleCards = [
  BattleCardDef(
    id: 'vanguard_knight',
    nameAr: 'فارس الطليعة',
    roleAr: 'مقاتل مدرّع متوازن',
    abilityAr: 'دفاع قوي وهجوم سيف سريع لقيادة الهجوم وصد الأعداء',
    rarity: CardRarity.common,
    type: CardType.meleeTroop,
    elixirCost: 3,
    baseHp: 310,
    baseDamage: 46,
    moveSpeed: 0.085,
    attackRange: 0.06,
    attackInterval: 1.05,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_knight.jpg',
    accentColor: Color(0xFF3B82F6),
  ),
  BattleCardDef(
    id: 'royal_archer',
    nameAr: 'رماة الملك',
    roleAr: 'وحدة رماية مزدوجة (×2)',
    abilityAr: 'يستدعي راميين يطلقان سهامًا سريعة من مسافة آمنة',
    rarity: CardRarity.common,
    type: CardType.rangedTroop,
    elixirCost: 3,
    spawnCount: 2,
    baseHp: 130,
    baseDamage: 34,
    moveSpeed: 0.09,
    attackRange: 0.22,
    attackInterval: 0.95,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_archer.jpg',
    accentColor: Color(0xFF10B981),
  ),
  BattleCardDef(
    id: 'swift_raider',
    nameAr: 'المغير السريع',
    roleAr: 'هجوم خاطف (×2)',
    abilityAr: 'سريع جدًا في عبور الجسر والانقضاض على الأبراج',
    rarity: CardRarity.rare,
    type: CardType.meleeTroop,
    elixirCost: 3,
    spawnCount: 2,
    baseHp: 155,
    baseDamage: 48,
    moveSpeed: 0.135,
    attackRange: 0.06,
    attackInterval: 0.80,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_raider.jpg',
    accentColor: Color(0xFF14B8A6),
  ),
  BattleCardDef(
    id: 'healing_banner',
    nameAr: 'راية الشفاء',
    roleAr: 'تعويذة دعم وعلاج',
    abilityAr: 'تزرع راية سحرية تشفي جميع قواتك داخل دائرتها فورًا',
    rarity: CardRarity.rare,
    type: CardType.spellHeal,
    elixirCost: 3,
    baseHp: 0,
    baseDamage: 185, // Heal amount
    moveSpeed: 0,
    attackRange: 0.19,
    attackInterval: 0,
    splashDamage: true,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_heal.jpg',
    accentColor: Color(0xFF22C55E),
  ),
  BattleCardDef(
    id: 'fire_rain',
    nameAr: 'عاصفة النيازك',
    roleAr: 'تعويذة دمار شامل',
    abilityAr: 'تمطر نيازك نارية تحرق جميع الأعداء والأبراج في المنطقة',
    rarity: CardRarity.epic,
    type: CardType.spellDamage,
    elixirCost: 4,
    baseHp: 0,
    baseDamage: 210,
    moveSpeed: 0,
    attackRange: 0.18,
    attackInterval: 0,
    splashDamage: true,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_firestorm.jpg',
    accentColor: Color(0xFFFF6D00),
  ),
  BattleCardDef(
    id: 'fire_mage',
    nameAr: 'ساحر اللهب',
    roleAr: 'ساحر ضرر جماعي',
    abilityAr: 'يطلق كرات نار متفجرة تقضي على مجموعات الأعداء',
    rarity: CardRarity.epic,
    type: CardType.rangedTroop,
    elixirCost: 5,
    baseHp: 215,
    baseDamage: 68,
    moveSpeed: 0.082,
    attackRange: 0.24,
    attackInterval: 1.25,
    splashDamage: true,
    unlockCost: 0,
    portraitAsset: 'assets/images/card_mage.jpg',
    accentColor: Color(0xFFEF4444),
  ),
  BattleCardDef(
    id: 'siege_golem',
    nameAr: 'عملاق الحصار',
    roleAr: 'مدمّر الأبراج الثقيل',
    abilityAr: 'يتجاهل الجنود ويتجه مباشرة لتحطيم أبراج وقلعة الخصم',
    rarity: CardRarity.epic,
    type: CardType.siegeTank,
    elixirCost: 6,
    baseHp: 740,
    baseDamage: 92,
    moveSpeed: 0.052,
    attackRange: 0.075,
    attackInterval: 1.55,
    targetsBuildingsOnly: true,
    unlockCost: 350,
    portraitAsset: 'assets/images/card_golem.jpg',
    accentColor: Color(0xFFF59E0B),
  ),
  BattleCardDef(
    id: 'royal_commander',
    nameAr: 'القائد الملكي',
    roleAr: 'بطل أسطوري',
    abilityAr: 'بطل مدرّع بضربات سيف متوهجة واسعة المدى وقدرة تحمل فائقة',
    rarity: CardRarity.legendary,
    type: CardType.hero,
    elixirCost: 5,
    baseHp: 560,
    baseDamage: 88,
    moveSpeed: 0.095,
    attackRange: 0.08,
    attackInterval: 1.0,
    splashDamage: true,
    unlockCost: 650,
    portraitAsset: 'assets/images/card_commander.jpg',
    accentColor: Color(0xFFFBBF24),
  ),
];

class KingdomUpgradeDef {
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

  const KingdomUpgradeDef({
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

  int costForLevel(int level) =>
      (baseCost * math.pow(costGrowth, level)).round();

  double valueAt(int level) => baseValue + perLevel * level;
}

const List<KingdomUpgradeDef> kKingdomUpgrades = [
  KingdomUpgradeDef(
    id: 'castle_hp',
    nameAr: 'صحة القلعة والأبراج',
    descAr: 'ترفع نقاط تحمل القلعة الرئيسية والأبراج الدفاعية وتطوّر مظهرها',
    category: UpgradeCategory.castle,
    icon: Icons.castle_rounded,
    maxLevel: 30,
    baseCost: 100,
    costGrowth: 1.30,
    baseValue: 1200,
    perLevel: 140,
    unitAr: 'صحة',
  ),
  KingdomUpgradeDef(
    id: 'tower_dmg',
    nameAr: 'قوة نيران الأبراج',
    descAr: 'تزيد ضرر السهام والقذائف التي تطلقها أبراجك أثناء المعركة',
    category: UpgradeCategory.castle,
    icon: Icons.gps_fixed_rounded,
    maxLevel: 30,
    baseCost: 110,
    costGrowth: 1.30,
    baseValue: 36,
    perLevel: 6,
    unitAr: 'ضرر',
  ),
  KingdomUpgradeDef(
    id: 'elixir_regen',
    nameAr: 'سرعة شحن الإكسير',
    descAr: 'تسرّع تجدد الإكسير لنشر المزيد من الجنود والبطاقات',
    category: UpgradeCategory.combat,
    icon: Icons.water_drop_rounded,
    maxLevel: 15,
    baseCost: 180,
    costGrowth: 1.42,
    baseValue: 1.0,
    perLevel: 0.06,
    unitAr: '×',
  ),
  KingdomUpgradeDef(
    id: 'troop_power',
    nameAr: 'قوة الجيش العامة',
    descAr: 'ترفع هجوم وصحة جميع قواتك وأبطالك في ساحة القتال',
    category: UpgradeCategory.combat,
    icon: Icons.military_tech_rounded,
    maxLevel: 25,
    baseCost: 150,
    costGrowth: 1.32,
    baseValue: 100,
    perLevel: 8,
    unitAr: '%',
  ),
  KingdomUpgradeDef(
    id: 'hero_mastery',
    nameAr: 'براعة الأبطال والتعاويذ',
    descAr: 'تعزّز ضرر التعاويذ النارية وفعالية الشفاء والأبطال',
    category: UpgradeCategory.combat,
    icon: Icons.auto_awesome_rounded,
    maxLevel: 20,
    baseCost: 170,
    costGrowth: 1.34,
    baseValue: 100,
    perLevel: 10,
    unitAr: '%',
  ),
];

class GoldMultiplierTier {
  final int tier;
  final double multiplier;
  final int cost;
  final String labelAr;

  const GoldMultiplierTier({
    required this.tier,
    required this.multiplier,
    required this.cost,
    required this.labelAr,
  });
}

const List<GoldMultiplierTier> kGoldMultipliers = [
  GoldMultiplierTier(tier: 1, multiplier: 1.5, cost: 300, labelAr: '×1.5 ذهب المعارك'),
  GoldMultiplierTier(tier: 2, multiplier: 2.0, cost: 750, labelAr: '×2 ذهب المعارك'),
  GoldMultiplierTier(tier: 3, multiplier: 3.0, cost: 1800, labelAr: '×3 ذهب المعارك'),
  GoldMultiplierTier(tier: 4, multiplier: 5.0, cost: 4500, labelAr: '×5 ذهب المعارك'),
  GoldMultiplierTier(tier: 5, multiplier: 10.0, cost: 12000, labelAr: '×10 ذهب أسطوري'),
];

class BattleChest {
  final String id;
  final ChestRarity rarity;
  final int arenaId;

  const BattleChest({
    required this.id,
    required this.rarity,
    required this.arenaId,
  });

  String get nameAr {
    switch (rarity) {
      case ChestRarity.wooden:
        return 'صندوق خشبي';
      case ChestRarity.silver:
        return 'صندوق فضي';
      case ChestRarity.golden:
        return 'صندوق ذهبي';
      case ChestRarity.royal:
        return 'صندوق ملكي';
    }
  }

  Color get color {
    switch (rarity) {
      case ChestRarity.wooden:
        return const Color(0xFFB45309);
      case ChestRarity.silver:
        return const Color(0xFF94A3B8);
      case ChestRarity.golden:
        return const Color(0xFFF59E0B);
      case ChestRarity.royal:
        return const Color(0xFFA855F7);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'rarity': rarity.index,
        'arenaId': arenaId,
      };

  factory BattleChest.fromJson(Map<String, dynamic> json) => BattleChest(
        id: json['id'] as String? ?? 'c1',
        rarity: ChestRarity.values[(json['rarity'] as int? ?? 0).clamp(0, 3)],
        arenaId: (json['arenaId'] as int? ?? 1).clamp(1, 6),
      );
}

class PlayerProgress {
  final int gold;
  final int gems;
  final int trophies;
  final int totalCrowns;
  final int wins;
  final int selectedKingdomId;
  final int multiplierTier;
  final Map<String, int> upgradeLevels;
  final Map<String, int> cardLevels; // >=1 unlocked
  final Map<String, int> cardCopies;
  final List<String> activeDeck; // 6-8 cards used in battle
  final List<BattleChest> chests; // up to 4 chest slots
  final String lastDailyClaimDate;
  final int dailyStreak;
  final double sfxVolume;
  final double musicVolume;

  const PlayerProgress({
    this.gold = 400,
    this.gems = 25,
    this.trophies = 0,
    this.totalCrowns = 0,
    this.wins = 0,
    this.selectedKingdomId = 1,
    this.multiplierTier = 0,
    this.upgradeLevels = const {},
    this.cardLevels = const {
      'vanguard_knight': 1,
      'royal_archer': 1,
      'swift_raider': 1,
      'healing_banner': 1,
      'fire_rain': 1,
      'fire_mage': 1,
    },
    this.cardCopies = const {
      'vanguard_knight': 2,
      'royal_archer': 2,
      'swift_raider': 1,
    },
    this.activeDeck = const [
      'vanguard_knight',
      'royal_archer',
      'swift_raider',
      'healing_banner',
      'fire_rain',
      'fire_mage',
    ],
    this.chests = const [
      BattleChest(id: 'starter_chest', rarity: ChestRarity.golden, arenaId: 1),
    ],
    this.lastDailyClaimDate = '',
    this.dailyStreak = 0,
    this.sfxVolume = 0.85,
    this.musicVolume = 0.55,
  });

  int getUpgradeLevel(String id) => upgradeLevels[id] ?? 0;
  int getCardLevel(String id) => cardLevels[id] ?? 0;
  int getCardCopies(String id) => cardCopies[id] ?? 0;
  bool isCardUnlocked(String id) => getCardLevel(id) > 0;

  int get castleLevel {
    int sum = 0;
    for (final v in upgradeLevels.values) {
      sum += v;
    }
    return 1 + (sum ~/ 2);
  }

  int get playerLevel => 1 + (castleLevel ~/ 2) + (wins ~/ 2);

  double get goldMultiplier {
    if (multiplierTier <= 0) return 1.0;
    return kGoldMultipliers[(multiplierTier - 1).clamp(0, kGoldMultipliers.length - 1)]
        .multiplier;
  }

  GoldMultiplierTier? get nextMultiplier =>
      multiplierTier < kGoldMultipliers.length ? kGoldMultipliers[multiplierTier] : null;

  ArenaKingdomDef get currentKingdom =>
      kKingdoms[(selectedKingdomId - 1).clamp(0, kKingdoms.length - 1)];

  bool isKingdomUnlocked(ArenaKingdomDef k) => trophies >= k.requiredTrophies;

  double get averageDeckElixir {
    if (activeDeck.isEmpty) return 3.5;
    double sum = 0;
    for (final id in activeDeck) {
      final def = kBattleCards.firstWhere((c) => c.id == id,
          orElse: () => kBattleCards.first);
      sum += def.elixirCost;
    }
    return sum / activeDeck.length;
  }

  double get mainCastleMaxHp =>
      kKingdomUpgrades[0].valueAt(getUpgradeLevel('castle_hp'));

  double get guardTowerMaxHp => mainCastleMaxHp * 0.62;

  double get towerAttackDamage =>
      kKingdomUpgrades[1].valueAt(getUpgradeLevel('tower_dmg'));

  double get elixirRegenMultiplier =>
      kKingdomUpgrades[2].valueAt(getUpgradeLevel('elixir_regen'));

  double get troopPowerMultiplier =>
      kKingdomUpgrades[3].valueAt(getUpgradeLevel('troop_power')) / 100.0;

  double get spellPowerMultiplier =>
      kKingdomUpgrades[4].valueAt(getUpgradeLevel('hero_mastery')) / 100.0;

  PlayerProgress copyWith({
    int? gold,
    int? gems,
    int? trophies,
    int? totalCrowns,
    int? wins,
    int? selectedKingdomId,
    int? multiplierTier,
    Map<String, int>? upgradeLevels,
    Map<String, int>? cardLevels,
    Map<String, int>? cardCopies,
    List<String>? activeDeck,
    List<BattleChest>? chests,
    String? lastDailyClaimDate,
    int? dailyStreak,
    double? sfxVolume,
    double? musicVolume,
  }) {
    return PlayerProgress(
      gold: gold ?? this.gold,
      gems: gems ?? this.gems,
      trophies: trophies ?? this.trophies,
      totalCrowns: totalCrowns ?? this.totalCrowns,
      wins: wins ?? this.wins,
      selectedKingdomId: selectedKingdomId ?? this.selectedKingdomId,
      multiplierTier: multiplierTier ?? this.multiplierTier,
      upgradeLevels: upgradeLevels ?? this.upgradeLevels,
      cardLevels: cardLevels ?? this.cardLevels,
      cardCopies: cardCopies ?? this.cardCopies,
      activeDeck: activeDeck ?? this.activeDeck,
      chests: chests ?? this.chests,
      lastDailyClaimDate: lastDailyClaimDate ?? this.lastDailyClaimDate,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      musicVolume: musicVolume ?? this.musicVolume,
    );
  }

  Map<String, dynamic> toJson() => {
        'gold': gold,
        'gems': gems,
        'trophies': trophies,
        'totalCrowns': totalCrowns,
        'wins': wins,
        'selectedKingdomId': selectedKingdomId,
        'multiplierTier': multiplierTier,
        'upgradeLevels': upgradeLevels,
        'cardLevels': cardLevels,
        'cardCopies': cardCopies,
        'activeDeck': activeDeck,
        'chests': chests.map((c) => c.toJson()).toList(),
        'lastDailyClaimDate': lastDailyClaimDate,
        'dailyStreak': dailyStreak,
        'sfxVolume': sfxVolume,
        'musicVolume': musicVolume,
      };

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final rawUp = (json['upgradeLevels'] as Map?) ?? {};
    final rawLvl = (json['cardLevels'] as Map?) ??
        {
          'vanguard_knight': 1,
          'royal_archer': 1,
          'swift_raider': 1,
          'healing_banner': 1,
          'fire_rain': 1,
          'fire_mage': 1,
        };
    final rawCopies = (json['cardCopies'] as Map?) ?? {};
    final rawDeck = List<String>.from(json['activeDeck'] as List? ??
        [
          'vanguard_knight',
          'royal_archer',
          'swift_raider',
          'healing_banner',
          'fire_rain',
          'fire_mage',
        ]);
    final rawChests = (json['chests'] as List? ?? [])
        .map((e) => BattleChest.fromJson(e as Map<String, dynamic>))
        .toList();

    return PlayerProgress(
      gold: (json['gold'] as num? ?? 400).toInt(),
      gems: (json['gems'] as num? ?? 25).toInt(),
      trophies: (json['trophies'] as num? ?? 0).toInt(),
      totalCrowns: (json['totalCrowns'] as num? ?? 0).toInt(),
      wins: (json['wins'] as num? ?? 0).toInt(),
      selectedKingdomId:
          (json['selectedKingdomId'] as num? ?? 1).toInt().clamp(1, 6),
      multiplierTier: (json['multiplierTier'] as num? ?? 0)
          .toInt()
          .clamp(0, kGoldMultipliers.length),
      upgradeLevels:
          rawUp.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      cardLevels:
          rawLvl.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      cardCopies:
          rawCopies.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      activeDeck: rawDeck.isEmpty
          ? ['vanguard_knight', 'royal_archer', 'swift_raider', 'fire_mage']
          : rawDeck,
      chests: rawChests,
      lastDailyClaimDate: json['lastDailyClaimDate'] as String? ?? '',
      dailyStreak: (json['dailyStreak'] as num? ?? 0).toInt(),
      sfxVolume: (json['sfxVolume'] as num? ?? 0.85).toDouble().clamp(0, 1),
      musicVolume: (json['musicVolume'] as num? ?? 0.55).toDouble().clamp(0, 1),
    );
  }

  String encode() => jsonEncode(toJson());
  static PlayerProgress decode(String raw) =>
      PlayerProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
