import 'package:flutter/material.dart';
import '../models/castle_models.dart';
import '../services/storage_service.dart';

class UpgradesScreen extends StatefulWidget {
  const UpgradesScreen({super.key});

  @override
  State<UpgradesScreen> createState() => _UpgradesScreenState();
}

class _UpgradesScreenState extends State<UpgradesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StorageService.instance,
      builder: (_, __) {
        final prog = StorageService.instance.progress;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFF0C1425),
            appBar: AppBar(
              backgroundColor: const Color(0xFF13203A),
              foregroundColor: Colors.white,
              title: const Text('تطوير القلعة',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              actions: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFBBF24)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on,
                          color: Color(0xFFFBBF24), size: 18),
                      const SizedBox(width: 5),
                      Text(
                        '${prog.coins}',
                        style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
              bottom: TabBar(
                controller: _tabs,
                indicatorColor: const Color(0xFFFBBF24),
                labelColor: const Color(0xFFFBBF24),
                unselectedLabelColor: Colors.white60,
                tabs: const [
                  Tab(icon: Icon(Icons.shield), text: 'الدفاع'),
                  Tab(icon: Icon(Icons.whatshot), text: 'الهجوم'),
                  Tab(icon: Icon(Icons.trending_up), text: 'مضاعفات الدخل'),
                ],
              ),
            ),
            body: TabBarView(
              controller: _tabs,
              children: [
                _buildUpgradeList(prog, UpgradeCategory.defense),
                _buildUpgradeList(prog, UpgradeCategory.attack),
                _buildMultipliersTab(prog),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUpgradeList(PlayerProgress prog, UpgradeCategory cat) {
    final list = kUpgrades.where((u) => u.category == cat).toList();
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final u = list[i];
        final lvl = prog.getUpgradeLevel(u.id);
        final isMax = lvl >= u.maxLevel;
        final cost = u.costForLevel(lvl);
        final canAfford = prog.coins >= cost && !isMax;
        final curVal = u.valueAt(lvl);
        final nextVal = u.valueAt(lvl + 1);
        final curStr = curVal == curVal.roundToDouble()
            ? '${curVal.round()}'
            : curVal.toStringAsFixed(2);
        final nextStr = nextVal == nextVal.roundToDouble()
            ? '${nextVal.round()}'
            : nextVal.toStringAsFixed(2);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF15223B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: canAfford
                  ? const Color(0xFFFBBF24).withValues(alpha: 0.7)
                  : Colors.white12,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (cat == UpgradeCategory.defense
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444))
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(u.icon,
                    color: cat == UpgradeCategory.defense
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFFF87171)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(u.nameAr,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)),
                        const SizedBox(width: 6),
                        Text('المستوى $lvl/${u.maxLevel}',
                            style: const TextStyle(
                                color: Color(0xFF38BDF8), fontSize: 11.5)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(u.descAr,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11.5)),
                    const SizedBox(height: 4),
                    Text(
                      isMax
                          ? 'القيمة الحالية: $curStr ${u.unitAr} (الحد الأقصى)'
                          : '$curStr ${u.unitAr}  ←  $nextStr ${u.unitAr}',
                      style: const TextStyle(
                          color: Color(0xFF4ADE80),
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMax
                      ? Colors.white12
                      : (canAfford
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFF283548)),
                  foregroundColor: canAfford ? Colors.black : Colors.white54,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: canAfford
                    ? () => StorageService.instance.purchaseUpgrade(u)
                    : null,
                child: Text(
                  isMax ? 'مكتمل' : '$cost',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMultipliersTab(PlayerProgress prog) {
    final next = prog.nextMultiplierTier;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFBBF24), width: 1.8),
          ),
          child: Column(
            children: [
              const Icon(Icons.auto_graph_rounded,
                  color: Color(0xFFFBBF24), size: 42),
              const SizedBox(height: 6),
              Text(
                'مضاعف الدخل الحالي: ×${prog.incomeMultiplier}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'يضاعف جميع العملات الذهبية التي تكسبها من لغز Block Blast ومعارك الدفاع والمكافآت اليومية بشكل دائم!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 14),
              if (next != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: prog.coins >= next.cost
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFF283548),
                      foregroundColor:
                          prog.coins >= next.cost ? Colors.black : Colors.white54,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: prog.coins >= next.cost
                        ? () => StorageService.instance.purchaseNextMultiplier()
                        : null,
                    icon: const Icon(Icons.upgrade_rounded),
                    label: Text(
                      'ترقية إلى ${next.labelAr} (${next.cost} ذهب)',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                )
              else
                const Text('وصلت إلى أقصى مضاعف دخل!',
                    style: TextStyle(
                        color: Color(0xFF4ADE80), fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...kMultiplierTiers.map((t) {
          final owned = prog.multiplierTier >= t.tier;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: owned
                  ? const Color(0xFF064E3B).withValues(alpha: 0.6)
                  : const Color(0xFF15223B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: owned ? const Color(0xFF34D399) : Colors.white12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      owned ? Icons.check_circle : Icons.lock_outline,
                      color: owned ? const Color(0xFF34D399) : Colors.white38,
                    ),
                    const SizedBox(width: 10),
                    Text(t.labelAr,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
                Text(
                  owned ? 'مفعّل' : '${t.cost} ذهب',
                  style: TextStyle(
                    color: owned ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
