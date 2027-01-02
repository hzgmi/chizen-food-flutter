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
            'تعيينات المطاعم داخل «$cityName»',
            trailing: SoftActionButton(
              label: 'تعيين سواق لمطعم',
              icon: Icons.add_rounded,
              color: ChzColors.foodOrangeLight,
              background: const Color(0x26FF7A00),
              onTap: () => showAddAssignmentDialog(context, cityName: cityName),
            ),
          ),
          const SizedBox(height: 10),
          _StoreAssignmentsSection(cityName: cityName, city: city),
          const SizedBox(height: 16),
          SectionTitle(
            'تعيينات قديمة على مستوى المدينة (${assignments.length})',
            trailing: null,
          ),
          const SizedBox(height: 10),
          if (assignments.isEmpty && orphanAssignments.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '🛵',
                text: 'لا توجد تعيينات قديمة على مستوى المدينة. استخدم "تعيين سواق لمطعم" للتعيين الجديد حسب المدينة+المطعم.',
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
                      onRemove: () => _removeLegacy(context, c, a),
                      onToggleDriver: () => _toggleDriver(context, c, a.driverId),
                    ),
                  ),
                for (final a in orphanAssignments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _OrphanRow(
                      cityName: cityName,
                      assignment: a,
                      onRemove: () => _removeLegacy(context, c, a),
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

  Future<void> _removeLegacy(BuildContext context, FoodController c, Assignment a) async {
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

class _StoreAssignmentsSection extends StatefulWidget {
  const _StoreAssignmentsSection({required this.cityName, required this.city});
  final String cityName;
  final CityInfo city;
  @override
  State<_StoreAssignmentsSection> createState() => _StoreAssignmentsSectionState();
}

class _StoreAssignmentsSectionState extends State<_StoreAssignmentsSection> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = FoodScope.read(context).loadConfig('food_restaurants');
  }

  String _storeCity(Map<String, dynamic> m) {
    final direct = asText(m['city'] ?? m['area'] ?? m['zone']).trim();
    if (direct.isNotEmpty) return direct;
    final addr = asText(m['address']).trim();
    for (final sep in const ['—', '–', '-', '|']) {
      final i = addr.indexOf(sep);
      if (i > 0) { final tail = addr.substring(i + sep.length).trim(); if (tail.isNotEmpty) return tail; }
    }
    return '';
  }
  String _storeId(Map<String, dynamic> m, int index) { final id = asText(m['id']).trim(); if (id.isNotEmpty) return id; final name = asText(m['name']).trim(); return name.isNotEmpty ? 'store_${name}_$index' : 'store_$index'; }
  String _storeName(Map<String, dynamic> m) => asText(m['name']).trim();

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        final raw = snap.data ?? const <String, dynamic>{};
        final list = raw['list'];
        final stores = <Map<String, dynamic>>[];
        if (list is List) {
          for (final item in list) {
            if (item is! Map) continue;
            final m = Map<String, dynamic>.from(item);
            if (m['active'] is bool && m['active'] == false) continue;
            final name = _storeName(m);
            if (name.isEmpty) continue;
            final sc = _storeCity(m);
            if (sc.isEmpty || sc == widget.cityName || sc == 'عدن') stores.add(m);
          }
        }
        final effective = stores.isEmpty && list is List
            ? [for (final item in list) if (item is Map) Map<String, dynamic>.from(item)].where((m) => _storeName(m).isNotEmpty).toList()
            : stores;

        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: ChzColors.foodOrange)));
        }

        // Build rows for stores that have assignments or a custom fee; also show all stores compactly.
        final rows = <Widget>[];
        for (var i = 0; i < effective.length; i++) {
          final m = effective[i];
          final storeId = _storeId(m, i);
          final storeName = _storeName(m);
          final assignments = c.validStoreAssignmentsFor(widget.cityName, storeId);
          final fee = c.storeFeeFor(widget.cityName, storeId);
          // show stores that have assignment/fee, or show first ones as manageable list
          final hasData = assignments.isNotEmpty || fee != null;
          if (!hasData) continue;
          rows.add(Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: ChzCard(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Text('🏪', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(storeName, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13.5, fontWeight: FontWeight.w900, color: Colors.white))),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0x1FFF7A00), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x55FF7A00))), child: Text(fee == null ? 'سعر افتراضي: ${formatMoney(widget.city.fee)}' : 'سعر العميل: ${formatMoney(fee)}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, fontWeight: FontWeight.w800, color: ChzColors.foodOrangeLight))),
                ]),
                const SizedBox(height: 8),
                if (assignments.isEmpty)
                  const Text('لا يوجد سواق معيّن لهذا المطعم بعد.', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: ChzColors.violet))
                else
                  for (final a in assignments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _StoreAssignmentRow(
                        assignment: a,
                        driver: c.driverById(a.driverId),
                        cityName: widget.cityName,
                        storeId: storeId,
                        storeName: storeName,
                      ),
                    ),
                const SizedBox(height: 6),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  SoftActionButton(label: 'إضافة سواق', icon: Icons.person_add_alt_1_rounded, color: ChzColors.foodOrangeLight, background: const Color(0x26FF7A00), onTap: () => showAddAssignmentDialog(context, cityName: widget.cityName, initialStoreId: storeId)),
                  SoftActionButton(label: 'سعر العميل', icon: Icons.edit_rounded, color: ChzColors.blueLight, background: const Color(0x263B82F6), onTap: () => showEditStoreFeeDialog(context, cityName: widget.cityName, storeId: storeId, storeName: storeName)),
                ]),
              ]),
            ),
          ));
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (rows.isEmpty)
            ChzCard(child: Column(children: [
              const SectionEmpty(icon: '🏪', text: 'لم يتم تعيين سواقين على مطاعم محددة بعد. اختر "تعيين سواق لمطعم" وحدد المدينة والمطعم والسعر.'),
              const SizedBox(height: 6),
              GradientButton(label: 'تعيين سواق لمطعم', icon: Icons.person_add_alt_1_rounded, gradient: ChzColors.foodGradient, onPressed: () => showAddAssignmentDialog(context, cityName: widget.cityName)),
            ]))
          else ...rows,
          if (effective.isNotEmpty) ...[
            const SizedBox(height: 6),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              collapsedIconColor: ChzColors.violet,
              iconColor: ChzColors.foodOrangeLight,
              title: Text('كل مطاعم المنطقة (${effective.length}) — تعيين/تسعير', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: ChzColors.violetSoft)),
              children: [
                for (var i = 0; i < effective.length; i++)
                  Builder(builder: (context) {
                    final m = effective[i]; final storeId = _storeId(m, i); final storeName = _storeName(m);
                    final fee = c.storeFeeFor(widget.cityName, storeId);
                    final count = c.validStoreAssignmentsFor(widget.cityName, storeId).length;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(storeName, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                      subtitle: Text(fee == null ? 'سعر العميل: افتراضي (${formatMoney(widget.city.fee)})' : 'سعر العميل: ${formatMoney(fee)} · سواقين: $count', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, color: ChzColors.violet)),
                      trailing: TextButton(onPressed: () => showAddAssignmentDialog(context, cityName: widget.cityName, initialStoreId: storeId), child: const Text('تعيين', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w800, color: ChzColors.foodOrangeLight))),
                    );
                  }),
              ],
            ),
          ],
        ]);
      },
    );
  }
}

class _StoreAssignmentRow extends StatelessWidget {
  const _StoreAssignmentRow({required this.assignment, required this.driver, required this.cityName, required this.storeId, required this.storeName});
  final Assignment assignment; final DriverRecord? driver; final String cityName; final String storeId; final String storeName;
  @override
  Widget build(BuildContext context) {
    final c = FoodScope.read(context);
    final d = driver;
    final name = d?.name ?? 'سواق محذوف';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: const Color(0x140A0825), borderRadius: BorderRadius.circular(10), border: Border.all(color: ChzColors.borderSoft)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: d == null ? ChzColors.redLight : Colors.white)),
          Text('مبلغ السواق: ${formatMoney(assignment.amount)}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, color: ChzColors.violet)),
        ])),
        IconButton(icon: const Icon(Icons.edit_rounded, size: 18, color: ChzColors.blueLight), onPressed: () => showEditAssignmentDialog(context, cityName: cityName, driverId: assignment.driverId, storeId: storeId, storeName: storeName), tooltip: 'تعديل المبلغ'),
        IconButton(icon: const Icon(Icons.remove_circle_outline_rounded, size: 18, color: ChzColors.redLight), onPressed: () async {
          final ok = await showConfirmDialog(context, title: 'إزالة التعيين', message: 'إزالة «$name» من «$storeName» ($cityName)؟', confirmLabel: 'إزالة', danger: true);
          if (!ok) return;
          final res = await c.removeStoreAssignment(city: cityName, storeId: storeId, storeName: storeName, driverId: assignment.driverId);
          if (!context.mounted) return;
          showChzSnack(context, res.isOk ? '✅ ${res.message ?? 'تمت الإزالة'}' : '⚠️ ${res.error}', error: !res.isOk);
        }, tooltip: 'إزالة'),
      ]),
    );
  }
}

