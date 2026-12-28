import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/build_info.dart';
import '../../core/diag.dart';
import '../../core/format.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final me = c.me;
    final updatedAt = c.data.updatedAtMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(c.data.updatedAtMs)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'الإعدادات',
            subtitle: 'الحساب، ملخص البيانات، ومعلومات التطبيق',
            icon: '⚙️',
          ),
          const SizedBox(height: 14),
          // ── الحساب ──
          ChzCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: ChzColors.foodGradient,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        initialOf(me?.name ?? 'م'),
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            me?.name ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              ToneBadge(
                                label: me?.roleLabel ?? 'مستخدم',
                                tone: (me?.isSuper ?? false) ? 'amber' : 'teal',
                              ),
                              ToneBadge(
                                label: me?.role ?? '—',
                                tone: 'gray',
                                fontSize: 9.5,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: ChzColors.borderSoft),
                const SizedBox(height: 8),
                InfoLine(icon: '📧', label: 'البريد الإلكتروني', value: me?.email ?? '—'),
                InfoLine(
                  icon: '📱',
                  label: 'رقم الهاتف',
                  value: (me?.phone ?? '').isEmpty ? '—' : me!.phone,
                ),
                InfoLine(icon: '🆔', label: 'معرّف الحساب (UID)', value: me?.uid ?? '—'),
                const SizedBox(height: 8),
                const Text(
                  'الصلاحيات: إدارة كاملة لسواقين شيزن فود وتعييناتهم ومبالغ التوصيل وأسعار توصيل المناطق للعميل. '
                  'وللمدير العام فقط: إدارة قسم «شيزن فود» (البنرات، المتاجر والأقسام، الوجبات والمنتجات، وأسعار توصيل عدن). '
                  'تُسجَّل جميع العمليات باسم الحساب في سجل النشاط.',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: ChzColors.violet,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ── ملخص البيانات ──
          ChzCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('ملخص البيانات'),
                const SizedBox(height: 6),
                InfoLine(
                  icon: '🧑‍🍳',
                  label: 'السواقين',
                  value: '${c.drivers.length} إجمالي · ${c.activeDrivers.length} نشط · ${c.inactiveDrivers.length} موقوف',
                ),
                InfoLine(
                  icon: '🗺️',
                  label: 'مناطق عدن',
                  value: '${c.cities.length} منطقة · ${c.coveredCities} مغطاة · ${c.uncoveredCities.length} بدون سواق',
                ),
                InfoLine(
                  icon: '📍',
                  label: 'تعيينات السواقين',
                  value: '${c.totalAssignments} تعيين',
                ),
                InfoLine(
                  icon: '🏷️',
                  label: 'متوسط سعر التوصيل للعميل',
                  value: c.averageCityFee == null ? '—' : formatMoney(c.averageCityFee),
                ),
                InfoLine(
                  icon: '💾',
                  label: 'آخر تعديل على البيانات',
                  value: updatedAt == null
                      ? '—'
                      : '${formatDateTimeFull(updatedAt)}'
                          '${c.data.updatedByName.isEmpty ? '' : ' · ${c.data.updatedByName}'}',
                ),
                InfoLine(
                  icon: '🔄',
                  label: 'آخر تحميل في التطبيق',
                  value: c.lastLoadedAt == null ? '—' : formatDateTimeFull(c.lastLoadedAt),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: GradientButton(
                        label: c.refreshing ? 'جاري التحديث...' : 'تحديث البيانات',
                        icon: Icons.refresh_rounded,
                        gradient: ChzColors.foodGradient,
                        expand: true,
                        busy: c.refreshing,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        onPressed: c.refreshing ? null : () => _refresh(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ── معلومات التطبيق ──
          ChzCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('عن التطبيق'),
                const SizedBox(height: 6),
                const InfoLine(
                  icon: '🍔',
                  label: 'التطبيق',
                  value: 'CHIZEN Food — إدارة توصيل شيزن فود',
                ),
                const InfoLine(
                  icon: '🏷️',
                  label: 'الإصدار',
                  value: '$kAppVersion  ($kBuildTag)',
                ),
                const InfoLine(
                  icon: '🗄️',
                  label: 'قاعدة البيانات',
                  value: 'Firebase · cheezan-app\n'
                      'config/food_delivery + config/pickup_areas\n'
                      'config/food_banners + config/food_restaurants + products',
                ),
                InfoLine(
                  icon: '📝',
                  label: 'سجل التشخيص',
                  value: Diag.path ?? 'غير متاح على هذا النظام',
                ),
                const SizedBox(height: 6),
                const Text(
                  'ما يميّز شيزن فود:',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: ChzColors.foodOrangeLight,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '• قائمة سواقين مستقلة: إضافة، تعديل، إيقاف/تفعيل، حذف، وبحث.\n'
                  '• استيراد مندوبي التوصيل الحاليين (delivery_mgr) من حسابات CHIZEN مع منع التكرار.\n'
                  '• مناطق عدن العشر تُقرأ مباشرة من إعدادات المتجر (config/pickup_areas).\n'
                  '• تعيين سواق واحد أو أكثر لكل منطقة، مع مبلغ توصيل خاص لكل سواق.\n'
                  '• تعديل سعر توصيل المنطقة للعميل (foodShippingFee) بمعاملة آمنة.\n'
                  '• قسم «شيزن فود» للمدير العام: بنرات الطعام، المتاجر والأقسام السبعة، الوجبات والمنتجات لكل متجر، وأسعار توصيل عدن.\n'
                  '• سجل نشاط كامل لكل العمليات + تدقيق في activity_log.',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: ChzColors.violetSoft,
                    height: 1.75,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'تسجيل الخروج',
            icon: Icons.logout_rounded,
            gradient: ChzColors.redGradient,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 13),
            fontSize: 14,
            onPressed: () => _logout(context),
          ),
        ],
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

  Future<void> _logout(BuildContext context) async {
    final c = FoodScope.read(context);
    final ok = await showConfirmDialog(
      context,
      title: 'تسجيل الخروج',
      message: 'هل تريد تسجيل الخروج من تطبيق شيزن فود؟',
      confirmLabel: 'تسجيل الخروج',
      danger: true,
    );
    if (!ok) return;
    await c.signOut();
  }
}
