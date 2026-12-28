import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';
import 'assign_dialogs.dart';
import 'city_detail_view.dart';

class CitiesView extends StatefulWidget {
  const CitiesView({super.key});

  @override
  State<CitiesView> createState() => _CitiesViewState();
}

class _CitiesViewState extends State<CitiesView> {
  String? _selectedCity;
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final selected = _selectedCity;
    if (selected != null) {
      final city = c.cityByName(selected);
      if (city != null) {
        return CityDetailView(
          key: ValueKey('city_$selected'),
          cityName: selected,
          onBack: () => setState(() => _selectedCity = null),
        );
      }
    }

    final highlighted = _highlightedCities(c);
    final covered = c.coveredCities;
    final total = c.cities.length;
    final pct = total == 0 ? 0 : ((covered / total) * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'المدن والتوصيل',
            subtitle: 'مناطق عدن: سعر التوصيل للعميل، والسواقون المعيّنون ومبالغهم',
            icon: '🗺️',
            actions: [
              SoftActionButton(
                label: c.refreshing ? 'تحديث...' : 'تحديث',
                icon: Icons.refresh_rounded,
                color: ChzColors.foodOrangeLight,
                background: const Color(0x26FF7A00),
                busy: c.refreshing,
                onTap: c.refreshing ? null : () => c.refresh(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ResponsiveGrid(
            minItemWidth: 165,
            maxColumns: 3,
            children: [
              KpiCard(
                icon: '🗺️',
                value: '$total',
                label: 'مناطق التوصيل في عدن',
                trend: 'من config/pickup_areas',
                accent: ChzColors.foodOrange,
                accent2: ChzColors.foodRose,
              ),
              KpiCard(
                icon: '✅',
                value: '$covered / $total',
                label: 'مناطق مغطاة بسواق نشط',
                trend: '$pct% تغطية',
                accent: ChzColors.green,
                accent2: ChzColors.teal,
              ),
              KpiCard(
                icon: '🏷️',
                value: c.averageCityFee == null ? '—' : formatMoney(c.averageCityFee),
                label: 'متوسط سعر التوصيل للعميل',
                trend: '${formatInt(c.totalAssignments)} تعيين سواق',
                accent: ChzColors.blue,
                accent2: ChzColors.cyan,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipPill(
                label: 'الكل ($total)',
                active: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              ChipPill(
                label: 'مغطاة ($covered)',
                active: _filter == 'covered',
                onTap: () => setState(() => _filter = 'covered'),
              ),
              ChipPill(
                label: 'بدون سواق (${total - covered})',
                active: _filter == 'uncovered',
                onTap: () => setState(() => _filter = 'uncovered'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (c.cities.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '🗺️',
                text: 'لا توجد مناطق توصيل في إعدادات المتجر (config/pickup_areas).\nتأكد من وجود قائمة «aden» في مستند إعدادات مناطق الاستلام.',
              ),
            )
          else if (highlighted.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '🔍',
                text: 'لا توجد مناطق مطابقة للفلتر الحالي.',
              ),
            )
          else
            ResponsiveGrid(
              minItemWidth: 300,
              maxColumns: 3,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final city in highlighted)
                  _CityCard(
                    city: city,
                    controller: c,
                    onOpen: () => setState(() => _selectedCity = city.name),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<CityInfo> _highlightedCities(FoodController c) {
    switch (_filter) {
      case 'covered':
        return c.cities.where((ci) => c.activeDriversInCity(ci.name) > 0).toList();
      case 'uncovered':
        return c.cities.where((ci) => c.activeDriversInCity(ci.name) == 0).toList();
      default:
        return c.cities;
    }
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({required this.city, required this.controller, required this.onOpen});

  final CityInfo city;
  final FoodController controller;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final activeCount = c.activeDriversInCity(city.name);
    final assignments = c.validAssignmentsFor(city.name);
    final covered = activeCount > 0;
    final stats = c.amountStatsFor(city.name);
    final busyFee = c.isBusy('fee_${city.name}');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: ChzCard(
          padding: const EdgeInsets.all(14),
          borderColor: covered ? ChzColors.border : const Color(0x55F59E0B),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: covered
                          ? ChzColors.foodSoftGradient
                          : ChzColors.amberGradient,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(city.icon, style: const TextStyle(fontSize: 20)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          city.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          city.deliveryTime.isEmpty
                              ? 'منطقة ${city.city.isEmpty ? 'عدن' : city.city}'
                              : 'مدة التوصيل: ${city.deliveryTime}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                  ToneBadge(
                    label: covered ? '$activeCount سواق نشط' : 'بدون سواق',
                    tone: covered ? 'green' : 'amber',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0x14FF7A00),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x33FF7A00)),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'سعر التوصيل للعميل',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ChzColors.violet,
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          formatMoney(city.fee),
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: ChzColors.foodOrangeLight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ChzIconButton(
                      icon: Icons.edit_rounded,
                      tooltip: 'تعديل سعر التوصيل للعميل',
                      size: 30,
                      iconSize: 14,
                      color: ChzColors.foodOrangeLight,
                      background: const Color(0x26FF7A00),
                      borderColor: const Color(0x55FF7A00),
                      onTap: busyFee ? null : () => showEditCityFeeDialog(context, cityName: city.name),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'التعيينات: ${assignments.length} سواق',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: ChzColors.violetSoft,
                      ),
                    ),
                  ),
                  if (stats != null)
                    Flexible(
                      child: Text(
                        stats.min == stats.max
                            ? 'مبلغ السواق: ${formatMoney(stats.min)}'
                            : 'مبالغ السواقين: ${formatAmount(stats.min)} – ${formatAmount(stats.max)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: ChzColors.blueLight,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  if (assignments.isEmpty)
                    const Expanded(
                      child: Text(
                        'لم يُعيَّن أي سواق بعد',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ChzColors.violet,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: SizedBox(
                        height: 28,
                        child: _AvatarStack(
                          driverIds: assignments.map((a) => a.driverId).toList(),
                          controller: c,
                        ),
                      ),
                    ),
                  Text(
                    'إدارة المنطقة',
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: ChzColors.foodOrangeLight,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.arrow_back_rounded, size: 15, color: ChzColors.foodOrangeLight),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.driverIds, required this.controller});

  final List<String> driverIds;
  final FoodController controller;

  @override
  Widget build(BuildContext context) {
    final shown = driverIds.take(5).toList();
    final rest = driverIds.length - shown.length;
    return Row(
      children: [
        for (var i = 0; i < shown.length; i++)
          Align(
            widthFactor: 0.72,
            child: Builder(
              builder: (context) {
                final d = controller.driverById(shown[i]);
                return Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: (d?.active ?? false)
                        ? ChzColors.foodGradient
                        : ChzColors.amberGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: ChzColors.cardBottom, width: 1.5),
                  ),
                  child: Text(
                    initialOf(d?.name ?? '؟'),
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),
        if (rest > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Text(
              '+$rest',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: ChzColors.violet,
              ),
            ),
          ),
      ],
    );
  }
}
