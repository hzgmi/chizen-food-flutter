import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';
import '../cities/assign_dialogs.dart';
import 'driver_form_dialog.dart';
import 'import_drivers_dialog.dart';

class DriversView extends StatefulWidget {
  const DriversView({super.key});

  @override
  State<DriversView> createState() => _DriversViewState();
}

class _DriversViewState extends State<DriversView> {
  final TextEditingController _search = TextEditingController();
  String _filter = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DriverRecord> _visibleDrivers(FoodController c) {
    final q = _search.text.trim().toLowerCase();
    final list = <DriverRecord>[];
    for (final d in c.drivers) {
      if (_filter == 'active' && !d.active) continue;
      if (_filter == 'inactive' && d.active) continue;
      if (_filter == 'unassigned' && _assignmentsOf(c, d.id).isNotEmpty) continue;
      if (q.isNotEmpty) {
        final hay = <String>[
          d.name,
          d.phone,
          d.vehicle,
          d.plate,
          d.email,
          d.notes,
          ..._assignmentsOf(c, d.id).map((a) => a.cityName),
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) continue;
      }
      list.add(d);
    }
    list.sort((a, b) {
      if (a.active != b.active) return a.active ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  List<({String cityName, String icon, double amount})> _assignmentsOf(
    FoodController c,
    String driverId,
  ) {
    final out = <({String cityName, String icon, double amount})>[];
    final seen = <String>{};
    for (final city in c.cities) {
      for (final a in c.assignmentsFor(city.name)) {
        if (a.driverId == driverId) {
          out.add((cityName: city.name, icon: city.icon, amount: a.amount));
          seen.add(city.name);
        }
      }
    }
    c.data.assignments.forEach((name, list) {
      if (seen.contains(name)) return;
      for (final a in list) {
        if (a.driverId == driverId) {
          out.add((cityName: name, icon: '📍', amount: a.amount));
        }
      }
    });
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final drivers = _visibleDrivers(c);
    final activeCount = c.activeDrivers.length;
    final inactiveCount = c.inactiveDrivers.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'قائمة السواقين',
            subtitle: 'إضافة وتعديل وإيقاف السواقين، واستيراد مندوبي التوصيل الحاليين',
            icon: '🧑‍🍳',
            actions: [
              SoftActionButton(
                label: 'استيراد المندوبين',
                icon: Icons.download_rounded,
                color: ChzColors.tealLight,
                background: const Color(0x2614B8A6),
                onTap: () => showImportDriversDialog(context),
              ),
              GradientButton(
                label: 'إضافة سواق',
                icon: Icons.person_add_alt_1_rounded,
                gradient: ChzColors.foodGradient,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                onPressed: () => showDriverFormDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            style: chzInputStyle,
            onChanged: (_) => setState(() {}),
            decoration: chzInput(
              hint: 'ابحث بالاسم، الهاتف، المركبة، أو المنطقة...',
              prefixIcon: const Padding(
                padding: EdgeInsetsDirectional.only(start: 12, end: 6),
                child: Icon(Icons.search_rounded, color: ChzColors.foodOrangeLight, size: 20),
              ),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح',
                      onPressed: () => setState(() => _search.clear()),
                      icon: const Icon(Icons.close_rounded, color: ChzColors.violet, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipPill(
                label: 'الكل (${c.drivers.length})',
                active: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              ChipPill(
                label: 'نشط ($activeCount)',
                active: _filter == 'active',
                onTap: () => setState(() => _filter = 'active'),
              ),
              ChipPill(
                label: 'موقوف ($inactiveCount)',
                active: _filter == 'inactive',
                onTap: () => setState(() => _filter = 'inactive'),
              ),
              ChipPill(
                label: 'بدون تعيين (${c.unassignedDriversCount})',
                active: _filter == 'unassigned',
                onTap: () => setState(() => _filter = 'unassigned'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (c.drivers.isEmpty)
            ChzCard(
              child: Column(
                children: [
                  const SectionEmpty(
                    icon: '🧑‍🍳',
                    text: 'لا يوجد سواقون في قائمة شيزن فود بعد.\nأضف سواقاً جديداً، أو استورد مندوبي التوصيل الحاليين (delivery_mgr) بضغطة واحدة.',
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      GradientButton(
                        label: 'إضافة سواق جديد',
                        icon: Icons.person_add_alt_1_rounded,
                        gradient: ChzColors.foodGradient,
                        onPressed: () => showDriverFormDialog(context),
                      ),
                      GradientButton(
                        label: 'استيراد المندوبين الحاليين',
                        icon: Icons.download_rounded,
                        gradient: ChzColors.tealGradient,
                        onPressed: () => showImportDriversDialog(context),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else if (drivers.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '🔍',
                text: 'لا توجد نتائج مطابقة للبحث أو الفلتر الحالي.',
              ),
            )
          else
            Column(
              children: [
                for (final d in drivers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DriverCard(
                      driver: d,
                      assignments: _assignmentsOf(c, d.id),
                      busy: c.isBusy('driver_${d.id}'),
                      onEdit: () => showDriverFormDialog(context, driver: d),
                      onToggle: () => _toggle(context, d),
                      onDelete: () => _delete(context, d, _assignmentsOf(c, d.id).length),
                      onAssign: () => showAssignDriverToCityDialog(context, driverId: d.id),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, DriverRecord d) async {
    final c = FoodScope.read(context);
    final res = await c.setDriverActive(d.id, !d.active);
    if (!context.mounted) return;
    if (res.isOk) {
      showChzSnack(context, '✅ ${res.message ?? 'تم التحديث'}');
    } else {
      showChzSnack(context, '⚠️ ${res.error}', error: true);
    }
  }

  Future<void> _delete(BuildContext context, DriverRecord d, int assignedCount) async {
    final c = FoodScope.read(context);
    final ok = await showConfirmDialog(
      context,
      title: 'حذف السواق «${d.name}»',
      message: assignedCount > 0
          ? 'سيُحذف السواق نهائياً من قائمة شيزن فود، وسيُزال من $assignedCount منطقة كان معيّناً عليها. لا يمكن التراجع عن هذا الإجراء.'
          : 'سيُحذف السواق نهائياً من قائمة شيزن فود. لا يمكن التراجع عن هذا الإجراء.',
      confirmLabel: 'حذف نهائي',
      danger: true,
    );
    if (!ok) return;
    final res = await c.deleteDriver(d.id);
    if (!context.mounted) return;
    if (res.isOk) {
      showChzSnack(context, '✅ ${res.message ?? 'تم الحذف'}');
    } else {
      showChzSnack(context, '⚠️ ${res.error}', error: true);
    }
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({
    required this.driver,
    required this.assignments,
    required this.busy,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
    required this.onAssign,
  });

  final DriverRecord driver;
  final List<({String cityName, String icon, double amount})> assignments;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final d = driver;
    final hasPhone = d.phone.trim().isNotEmpty;
    return ChzCard(
      padding: const EdgeInsets.all(14),
      borderColor: d.active ? ChzColors.border : const Color(0x55F59E0B),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: d.active ? ChzColors.foodGradient : ChzColors.amberGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  initialOf(d.name),
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.name.isEmpty ? 'سواق بدون اسم' : d.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 15,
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
                    if (hasPhone) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(Icons.phone_iphone_rounded,
                              size: 14, color: ChzColors.foodOrangeLight),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              d.phone,
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (d.vehicle.isNotEmpty || d.plate.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (d.vehicle.isNotEmpty)
                            MiniPill(
                              label: d.vehicle,
                              icon: '🛵',
                              color: ChzColors.violetSoft,
                              background: const Color(0x1F9B4DFF),
                            ),
                          if (d.plate.isNotEmpty)
                            MiniPill(
                              label: d.plate,
                              icon: '🔖',
                              color: ChzColors.violetSoft,
                              background: const Color(0x1F9B4DFF),
                            ),
                        ],
                      ),
                    ],
                    if (d.email.isNotEmpty && d.imported) ...[
                      const SizedBox(height: 5),
                      Text(
                        d.email,
                        textDirection: TextDirection.ltr,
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
                    if (d.notes.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        d.notes,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ChzColors.violet,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (assignments.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x14F59E0B),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0x33F59E0B)),
              ),
              child: const Row(
                children: [
                  Text('📍', style: TextStyle(fontSize: 13)),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'غير معيّن على أي منطقة بعد',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ChzColors.amberLight,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in assignments)
                  MiniPill(
                    label: '${a.cityName} · ${formatMoney(a.amount)}',
                    icon: a.icon,
                    color: ChzColors.foodOrangeLight,
                    background: const Color(0x1FFF7A00),
                  ),
              ],
            ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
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
                      text: 'مرحباً ${d.name}، بخصوص توصيلات شيزن فود',
                    ),
                  ),
                ),
              if (d.active)
                SoftActionButton(
                  label: 'تعيين على مدينة',
                  icon: Icons.add_location_alt_rounded,
                  color: ChzColors.foodOrangeLight,
                  background: const Color(0x26FF7A00),
                  onTap: busy ? null : onAssign,
                ),
              SoftActionButton(
                label: 'تعديل',
                icon: Icons.edit_rounded,
                color: ChzColors.blueLight,
                background: const Color(0x263B82F6),
                onTap: busy ? null : onEdit,
              ),
              SoftActionButton(
                label: d.active ? 'إيقاف' : 'تفعيل',
                icon: d.active ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                color: d.active ? ChzColors.amberLight : ChzColors.greenLight,
                background: d.active ? const Color(0x26F59E0B) : const Color(0x2622C55E),
                busy: busy,
                onTap: busy ? null : onToggle,
              ),
              SoftActionButton(
                label: 'حذف',
                icon: Icons.delete_outline_rounded,
                color: ChzColors.redLight,
                background: const Color(0x26EF4444),
                onTap: busy ? null : onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
