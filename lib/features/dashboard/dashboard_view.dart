import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';
import '../shell/food_shell.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.onNavigate});

  final void Function(FoodTab tab) onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final uncovered = c.uncoveredCities;
    final activePct = c.cities.isEmpty
        ? 0
        : ((c.coveredCities / c.cities.length) * 100).round();

    return RefreshIndicator(
      color: ChzColors.foodOrange,
      backgroundColor: ChzColors.layer,
      onRefresh: () async {
        final err = await c.refresh();
        if (!context.mounted) return;
        if (err != null) showChzSnack(context, '⚠️ $err', error: true);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'لوحة شيزن فود',
              subtitle: 'إدارة سواقين التوصيل وتغطية مناطق عدن ومبالغ التوصيل',
              icon: '🍔',
              actions: [
                SoftActionButton(
                  label: c.refreshing ? 'تحديث...' : 'تحديث',
                  icon: Icons.refresh_rounded,
                  color: ChzColors.foodOrangeLight,
                  background: const Color(0x26FF7A00),
                  busy: c.refreshing,
                  onTap: c.refreshing ? null : () => _refresh(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (c.drivers.isEmpty) ...[
              _StartCard(onNavigate: onNavigate),
              const SizedBox(height: 14),
            ],
            ResponsiveGrid(
              minItemWidth: 160,
              maxColumns: 4,
              children: [
                KpiCard(
                  icon: '🧑‍🍳',
                  value: formatInt(c.activeDrivers.length),
                  label: 'السواقين النشطين',
                  trend: 'من أصل ${formatInt(c.drivers.length)} سواق',
                  accent: ChzColors.foodOrange,
                  accent2: ChzColors.foodRose,
                ),
                KpiCard(
                  icon: '📍',
                  value: formatInt(c.driversWithAssignments),
                  label: 'سواقين لديهم تعيينات',
                  trend: c.unassignedDriversCount == 0
                      ? 'كل السواقين موزّعون'
                      : '${c.unassignedDriversCount} بدون تعيين',
                  accent: ChzColors.purple,
                  accent2: ChzColors.pink,
                ),
                KpiCard(
                  icon: '🗺️',
                  value: '${c.coveredCities} / ${c.cities.length}',
                  label: 'مناطق مغطاة بسواق نشط',
                  trend: '$activePct% من مناطق عدن',
                  accent: ChzColors.green,
                  accent2: ChzColors.teal,
                ),
                KpiCard(
                  icon: '💵',
                  value: formatInt(c.totalAssignments),
                  label: 'إجمالي التعيينات',
                  trend: c.averageCityFee == null
                      ? '—'
                      : 'متوسط سعر التوصيل ${formatMoney(c.averageCityFee)}',
                  accent: ChzColors.blue,
                  accent2: ChzColors.cyan,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (uncovered.isNotEmpty) ...[
              _UncoveredCard(
                cities: uncovered,
                onManage: () => onNavigate(FoodTab.cities),
              ),
              const SizedBox(height: 16),
            ],
            SectionTitle(
              'تغطية مناطق عدن',
              trailing: SoftActionButton(
                label: 'إدارة المناطق',
                icon: Icons.tune_rounded,
                color: ChzColors.foodOrangeLight,
                background: const Color(0x26FF7A00),
                onTap: () => onNavigate(FoodTab.cities),
              ),
            ),
            const SizedBox(height: 10),
            if (c.cities.isEmpty)
              const SectionEmpty(
                icon: '🗺️',
                text: 'لا توجد مناطق توصيل في إعدادات المتجر (config/pickup_areas).',
              )
            else
              ResponsiveGrid(
                minItemWidth: 250,
                maxColumns: 3,
                children: [
                  for (final city in c.cities)
                    _DashboardCityCard(
                      city: city,
                      activeDrivers: c.activeDriversInCity(city.name),
                      totalAssignments: c.validAssignmentsFor(city.name).length,
                      onTap: () => onNavigate(FoodTab.cities),
                    ),
                ],
              ),
            const SizedBox(height: 18),
            SectionTitle(
              'آخر النشاطات',
              trailing: SoftActionButton(
                label: 'سجل النشاط',
                icon: Icons.history_rounded,
                onTap: () => onNavigate(FoodTab.activity),
              ),
            ),
            const SizedBox(height: 10),
            ChzCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: c.data.log.isEmpty
                  ? const SectionEmpty(
                      icon: '📝',
                      text: 'لا يوجد نشاط مسجّل بعد — ستظهر هنا كل الإضافات والتعديلات على السواقين والمناطق.',
                    )
                  : Column(
                      children: [
                        for (final e in c.data.log.take(6))
                          _MiniLogRow(entry: e),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh(BuildContext context) async {
    final c = FoodScope.read(context);
    final err = await c.refresh();
    if (!context.mounted) return;
    if (err != null) {
      showChzSnack(context, '⚠️ $err', error: true);
    } else {
      showChzSnack(context, '✅ تم تحديث البيانات');
    }
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onNavigate});

  final void Function(FoodTab tab) onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: ChzColors.foodGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: ChzColors.foodOrange.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🚀 ابدأ إعداد توصيل شيزن فود',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'أضف السواقين أو استورد مندوبي التوصيل الحاليين (delivery_mgr) بضغطة واحدة، ثم وزّعهم على مناطق عدن وحدّد مبلغ التوصيل لكل سواق.',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _WhiteAction(
                icon: Icons.person_add_alt_1_rounded,
                label: 'قائمة السواقين',
                onTap: () => onNavigate(FoodTab.drivers),
              ),
              _WhiteAction(
                icon: Icons.location_city_rounded,
                label: 'المدن والتوصيل',
                onTap: () => onNavigate(FoodTab.cities),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WhiteAction extends StatelessWidget {
  const _WhiteAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(11),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UncoveredCard extends StatelessWidget {
  const _UncoveredCard({required this.cities, required this.onManage});

  final List<CityInfo> cities;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x1AF59E0B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x55F59E0B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${cities.length} منطقة بدون سواق نشط',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: ChzColors.amberLight,
                  ),
                ),
              ),
              SoftActionButton(
                label: 'تعيين سواقين',
                icon: Icons.add_location_alt_rounded,
                color: ChzColors.amberLight,
                background: const Color(0x26F59E0B),
                onTap: onManage,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final city in cities)
                MiniPill(
                  label: '${city.icon} ${city.name}',
                  color: ChzColors.amberLight,
                  background: const Color(0x26F59E0B),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardCityCard extends StatelessWidget {
  const _DashboardCityCard({
    required this.city,
    required this.activeDrivers,
    required this.totalAssignments,
    required this.onTap,
  });

  final CityInfo city;
  final int activeDrivers;
  final int totalAssignments;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final covered = activeDrivers > 0;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ChzCard(
          padding: const EdgeInsets.all(13),
          borderColor: covered ? ChzColors.border : const Color(0x55F59E0B),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(city.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      city.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  ToneBadge(
                    label: covered ? '$activeDrivers نشط' : 'بدون سواق',
                    tone: covered ? 'green' : 'amber',
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'سعر التوصيل للعميل',
                      value: formatMoney(city.fee),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'التعيينات',
                      value: '$totalAssignments سواق',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: ChzColors.violet,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _MiniLogRow extends StatelessWidget {
  const _MiniLogRow({required this.entry});

  final DeliveryLogEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(actionIcon(entry.action), style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.summary,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.actorName} · ${formatAge(entry.atDate)}',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: ChzColors.violet,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
