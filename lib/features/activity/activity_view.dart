import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';

class ActivityView extends StatefulWidget {
  const ActivityView({super.key});

  @override
  State<ActivityView> createState() => _ActivityViewState();
}

class _ActivityViewState extends State<ActivityView> {
  String _group = 'all';

  static const Map<String, List<String>> _groups = {
    'drivers': [
      FoodActions.driverAdded,
      FoodActions.driverUpdated,
      FoodActions.driverDeleted,
      FoodActions.driverActivated,
      FoodActions.driverDeactivated,
    ],
    'import': [FoodActions.driversImported],
    'assignments': [
      FoodActions.driverAssigned,
      FoodActions.assignmentUpdated,
      FoodActions.assignmentRemoved,
    ],
    'fees': [FoodActions.cityFeeUpdated],
  };

  bool _matches(DeliveryLogEntry e) {
    if (_group == 'all') return true;
    final actions = _groups[_group];
    if (actions == null) return true;
    return actions.contains(e.action);
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final log = c.data.log.where(_matches).toList();

    int countOf(String group) {
      final actions = _groups[group];
      if (actions == null) return c.data.log.length;
      return c.data.log.where((e) => actions.contains(e.action)).length;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'سجل النشاط',
            subtitle: 'كل الإضافات والتعديلات على السواقين والمناطق ومبالغ التوصيل',
            icon: '📜',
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipPill(
                label: 'الكل (${c.data.log.length})',
                active: _group == 'all',
                onTap: () => setState(() => _group = 'all'),
              ),
              ChipPill(
                label: 'السواقين (${countOf('drivers')})',
                active: _group == 'drivers',
                onTap: () => setState(() => _group = 'drivers'),
              ),
              ChipPill(
                label: 'الاستيراد (${countOf('import')})',
                active: _group == 'import',
                onTap: () => setState(() => _group = 'import'),
              ),
              ChipPill(
                label: 'التعيينات (${countOf('assignments')})',
                active: _group == 'assignments',
                onTap: () => setState(() => _group = 'assignments'),
              ),
              ChipPill(
                label: 'أسعار المناطق (${countOf('fees')})',
                active: _group == 'fees',
                onTap: () => setState(() => _group = 'fees'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (c.data.log.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '📝',
                text: 'لا يوجد نشاط مسجّل بعد.\nستظهر هنا كل عملية إضافة أو تعديل أو حذف تقوم بها على السواقين والمناطق ومبالغ التوصيل.',
              ),
            )
          else if (log.isEmpty)
            const ChzCard(
              child: SectionEmpty(
                icon: '🔍',
                text: 'لا توجد عمليات في هذا التصنيف.',
              ),
            )
          else
            ChzCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < log.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: ChzColors.borderSoft),
                    _LogRow(entry: log[i]),
                  ],
                ],
              ),
            ),
          if (c.data.updatedAtMs > 0) ...[
            const SizedBox(height: 12),
            Text(
              'آخر تحديث للبيانات: ${formatDateTimeFull(DateTime.fromMillisecondsSinceEpoch(c.data.updatedAtMs))}'
              '${c.data.updatedByName.isEmpty ? '' : ' بواسطة ${c.data.updatedByName}'}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: ChzColors.violet.withValues(alpha: 0.75),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry});

  final DeliveryLogEntry entry;

  String _roleLabel(String role) {
    switch (role) {
      case 'super_admin':
      case 'superadmin':
        return 'المدير العام';
      case 'food_mgr':
        return 'مدير شيزن فود';
      case 'delivery_mgr':
        return 'مدير التوصيل';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = actionTone(entry.action);
    final bg = ToneBadge.bgFor(tone);
    final fg = ToneBadge.fgFor(tone);
    final at = entry.atDate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(actionIcon(entry.action), style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.summary.isEmpty ? entry.action : entry.summary,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '👤 ${entry.actorName.isEmpty ? 'مستخدم' : entry.actorName}'
                      '${entry.actorRole.isEmpty ? '' : ' · ${_roleLabel(entry.actorRole)}'}',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    Text(
                      '🕒 ${at == null ? '—' : formatDateTimeFull(at)}',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: ChzColors.violet,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
