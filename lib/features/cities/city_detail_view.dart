import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';
import 'assign_dialogs.dart';

class CityDetailView extends StatelessWidget {
  const CityDetailView({super.key, required this.cityName, required this.onBack});

  final String cityName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final city = c.cityByName(cityName);

    if (city == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SoftActionButton(
              label: 'رجوع إلى المناطق',
              icon: Icons.arrow_back_rounded,
              color: ChzColors.foodOrangeLight,
              background: const Color(0x26FF7A00),
              onTap: onBack,
            ),
            const SizedBox(height: 14),
            const ChzCard(
              child: SectionEmpty(
                icon: '🔍',
                text: 'المنطقة غير موجودة في إعدادات المتجر حالياً — ربما عُدّلت من جهاز آخر.',
              ),
            ),
          ],
        ),
      );
    }

    final assignments = c.validAssignmentsFor(cityName);
    final stats = c.amountStatsFor(cityName);
    final activeCount = c.activeDriversInCity(cityName);
    final busyFee = c.isBusy('fee_$cityName');
    final orphanAssignments = c
        .assignmentsFor(cityName)
        .where((a) => c.driverById(a.driverId) == null)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: '${city.icon} ${city.name}',
            subtitle: 'إدارة سعر التوصيل للعميل وتعيين السواقين ومبالغهم في هذه المنطقة',
            icon: '📍',
            actions: [
              SoftActionButton(
                label: 'رجوع للمناطق',
                icon: Icons.arrow_back_rounded,
                color: ChzColors.violetSoft,
                onTap: onBack,
              ),
              GradientButton(
                label: 'إضافة سواق للمنطقة',
                icon: Icons.person_add_alt_1_rounded,
                gradient: ChzColors.foodGradient,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                onPressed: () => showAddAssignmentDialog(context, cityName: cityName),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ── بطاقة سعر التوصيل للعميل ──
          Container(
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
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '🏷️ سعر التوصيل للعميل (شيزن فود)',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        city.deliveryTime.isEmpty ? 'foodShippingFee' : city.deliveryTime,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  formatMoney(city.fee),
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'يُطبَّق هذا السعر على طلبات شيزن فود في هذه المنطقة ويُحفظ مباشرة في إعدادات المتجر.',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _WhiteButton(
                      icon: Icons.edit_rounded,
                      label: 'تعديل سعر التوصيل',
                      onTap: busyFee
                          ? null
                          : () => showEditCityFeeDialog(context, cityName: cityName),
                    ),
                    _WhiteButton(
                      icon: Icons.person_add_alt_1_rounded,
                      label: 'إضافة سواق',
                      onTap: () => showAddAssignmentDialog(context, cityName: cityName),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ResponsiveGrid(
            minItemWidth: 150,
            maxColumns: 3,
            children: [
              KpiCard(
                icon: '🧑‍🍳',
                value: formatInt(activeCount),
                label: 'سواقون نشطون في المنطقة',
                trend: '${assignments.length} إجمالي التعيينات',
                accent: ChzColors.green,
                accent2: ChzColors.teal,
              ),
              KpiCard(
                icon: '💵',
                value: stats == null ? '—' : formatMoney(stats.avg),
                label: 'متوسط مبلغ التوصيل للسواقين',
                trend: stats == null
                    ? 'لا توجد تعيينات'
                    : stats.min == stats.max
                        ? 'المبلغ الموحّد: ${formatMoney(stats.min)}'
                        : 'من ${formatAmount(stats.min)} إلى ${formatAmount(stats.max)}',
                accent: ChzColors.blue,
                accent2: ChzColors.cyan,
              ),
              KpiCard(
                icon: '🏷️',
                value: stats == null ? '—' : formatMoney(stats.max),
                label: 'أعلى مبلغ لسواق في المنطقة',
                trend: stats == null
                    ? '—'
                    : 'سعر العميل: ${formatMoney(city.fee)}',
                accent: ChzColors.foodOrange,
                accent2: ChzColors.foodRose,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SectionTitle(
            'السواقون المعيّنون على «$cityName» (${assignments.length})',
            trailing: SoftActionButton(
              label: 'إضافة سواق',
              icon: Icons.add_rounded,
              color: ChzColors.foodOrangeLight,
              background: const Color(0x26FF7A00),
              onTap: () => showAddAssignmentDialog(context, cityName: cityName),
            ),
          ),
          const SizedBox(height: 10),
          if (assignments.isEmpty && orphanAssignments.isEmpty)
            ChzCard(
              child: Column(
                children: [
                  const SectionEmpty(
                    icon: '🛵',
                    text: 'لم يُعيَّن أي سواق على هذه المنطقة بعد.\nأضف سواقاً وحدّد مبلغ التوصيل الخاص به في هذه المنطقة.',
                  ),
                  const SizedBox(height: 4),
                  GradientButton(
                    label: 'إضافة سواق للمنطقة',
                    icon: Icons.person_add_alt_1_rounded,
                    gradient: ChzColors.foodGradient,
                    onPressed: () => showAddAssignmentDialog(context, cityName: cityName),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final a in assignments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _AssignmentRow(
                      city: city,
                      assignment: a,
                      driver: c.driverById(a.driverId),
                      busy: c.isBusy('assign_${cityName}_${a.driverId}'),
                      onEdit: () => showEditAssignmentDialog(
                        context,
                        cityName: cityName,
                        driverId: a.driverId,
                      ),
                      onRemove: () => _remove(context, c, a),
                      onToggleDriver: () => _toggleDriver(context, c, a.driverId),
                    ),
                  ),
                for (final a in orphanAssignments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _OrphanRow(
                      cityName: cityName,
                      assignment: a,
                      onRemove: () => _remove(context, c, a),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x140A0825),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: ChzColors.borderSoft),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💡', style: TextStyle(fontSize: 15)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'سعر التوصيل للعميل يحدّده المتجر لكل منطقة (يظهر للعميل عند الطلب). أما مبلغ التوصيل لكل سواق فهو الاتفاق الخاص بين الإدارة والسواق في تلك المنطقة، وقد يختلف من سواق لآخر.',
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ChzColors.violetSoft,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _remove(BuildContext context, FoodController c, Assignment a) async {
    final d = c.driverById(a.driverId);
    final ok = await showConfirmDialog(
      context,
      title: 'إزالة السواق من المنطقة',
      message:
          'هل تريد إزالة «${d?.name ?? 'السواق'}» من منطقة «$cityName»؟ (سيُحذف التعيين ومبلغ ${formatMoney(a.amount)} الخاص به في هذه المنطقة فقط).',
      confirmLabel: 'إزالة',
      danger: true,
    );
    if (!ok) return;
    final res = await c.removeAssignment(city: cityName, driverId: a.driverId);
    if (!context.mounted) return;
    if (res.isOk) {
      showChzSnack(context, '✅ ${res.message ?? 'تمت الإزالة'}');
    } else {
      showChzSnack(context, '⚠️ ${res.error}', error: true);
    }
  }

  Future<void> _toggleDriver(BuildContext context, FoodController c, String driverId) async {
    final d = c.driverById(driverId);
    if (d == null) return;
    final res = await c.setDriverActive(driverId, !d.active);
    if (!context.mounted) return;
    if (res.isOk) {
      showChzSnack(context, '✅ ${res.message ?? 'تم التحديث'}');
    } else {
      showChzSnack(context, '⚠️ ${res.error}', error: true);
    }
  }
}

class _WhiteButton extends StatelessWidget {
  const _WhiteButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.white.withValues(alpha: enabled ? 0.2 : 0.08),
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

class _AssignmentRow extends StatelessWidget {
  const _AssignmentRow({
    required this.city,
    required this.assignment,
    required this.driver,
    required this.busy,
    required this.onEdit,
    required this.onRemove,
    required this.onToggleDriver,
  });

  final CityInfo city;
  final Assignment assignment;
  final DriverRecord? driver;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onToggleDriver;

  @override
  Widget build(BuildContext context) {
    final d = driver!;
    final diff = assignment.amount - city.fee;
    final hasPhone = d.phone.trim().isNotEmpty;
    return ChzCard(
      padding: const EdgeInsets.all(13),
      borderColor: d.active ? ChzColors.border : const Color(0x55F59E0B),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: d.active ? ChzColors.foodGradient : ChzColors.amberGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  initialOf(d.name),
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            d.name.isEmpty ? 'سواق بدون اسم' : d.name,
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
                        const SizedBox(width: 6),
                        ToneBadge(
                          label: d.active ? 'نشط' : 'موقوف',
                          tone: d.active ? 'green' : 'amber',
                        ),
                        if (d.imported) ...[
                          const SizedBox(width: 5),
                          const MiniPill(
                            label: 'مستورد',
                            icon: '📥',
                            color: ChzColors.tealLight,
                            background: Color(0x2614B8A6),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hasPhone)
                          Text(
                            d.phone,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: ChzColors.violetSoft,
                            ),
                          ),
                        if (d.vehicle.isNotEmpty)
                          Text(
                            '🛵 ${d.vehicle}',
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: ChzColors.violet,
                            ),
                          ),
                        if (d.plate.isNotEmpty)
                          Text(
                            '🔖 ${d.plate}',
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: ChzColors.violet,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // المبلغ الخاص بالسواق في هذه المدينة
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0x1FFF7A00),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x55FF7A00)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'مبلغ السواق',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: ChzColors.violet,
                      ),
                    ),
                    Text(
                      formatMoney(assignment.amount),
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: ChzColors.foodOrangeLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  (diff.abs() < 0.005)
                      ? 'مطابق لسعر التوصيل للعميل في المنطقة'
                      : diff > 0
                          ? 'أعلى من سعر العميل بـ ${formatMoney(diff)}'
                          : 'أقل من سعر العميل بـ ${formatMoney(-diff)}',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: diff.abs() < 0.005
                        ? ChzColors.greenLight
                        : diff > 0
                            ? ChzColors.amberLight
                            : ChzColors.blueLight,
                  ),
                ),
              ),
              if (assignment.assignedAt > 0)
                Text(
                  'عُيّن ${formatDate(DateTime.fromMillisecondsSinceEpoch(assignment.assignedAt))}',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: ChzColors.violet,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              SoftActionButton(
                label: 'تعديل المبلغ',
                icon: Icons.edit_rounded,
                color: ChzColors.blueLight,
                background: const Color(0x263B82F6),
                busy: busy,
                onTap: busy ? null : onEdit,
              ),
              if (hasPhone)
                SoftActionButton(
                  label: 'اتصال',
                  icon: Icons.call_rounded,
                  color: ChzColors.greenLight,
                  background: const Color(0x2622C55E),
                  onTap: () => openExternal(context, telUrl(d.phone)),
                ),
              if (hasPhone)
                SoftActionButton(
                  label: 'واتساب',
                  icon: Icons.chat_rounded,
                  color: ChzColors.tealLight,
                  background: const Color(0x2614B8A6),
                  onTap: () => openExternal(
                    context,
                    whatsappUrl(
                      d.phone,
                      text: 'مرحباً ${d.name}، بخصوص توصيلات شيزن فود في منطقة ${city.name}',
                    ),
                  ),
                ),
              SoftActionButton(
                label: d.active ? 'إيقاف السواق' : 'تفعيل السواق',
                icon: d.active
                    ? Icons.pause_circle_outline_rounded
                    : Icons.play_circle_outline_rounded,
                color: d.active ? ChzColors.amberLight : ChzColors.greenLight,
                background:
                    d.active ? const Color(0x26F59E0B) : const Color(0x2622C55E),
                onTap: busy ? null : onToggleDriver,
              ),
              SoftActionButton(
                label: 'إزالة من المنطقة',
                icon: Icons.remove_circle_outline_rounded,
                color: ChzColors.redLight,
                background: const Color(0x26EF4444),
                onTap: busy ? null : onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrphanRow extends StatelessWidget {
  const _OrphanRow({
    required this.cityName,
    required this.assignment,
    required this.onRemove,
  });

  final String cityName;
  final Assignment assignment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ChzCard(
      padding: const EdgeInsets.all(12),
      borderColor: const Color(0x55EF4444),
      child: Row(
        children: [
          const Text('❓', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'تعيين يشير إلى سواق غير موجود (${assignment.driverId}) بمبلغ ${formatMoney(assignment.amount)}.',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ChzColors.violetSoft,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SoftActionButton(
            label: 'إزالة',
            icon: Icons.delete_outline_rounded,
            color: ChzColors.redLight,
            background: const Color(0x26EF4444),
            onTap: onRemove,
          ),
        ],
      ),
    );
  }
}
