import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../activity/activity_view.dart';
import '../cities/cities_view.dart';
import '../dashboard/dashboard_view.dart';
import '../drivers/drivers_view.dart';
import '../food_hub/food_hub_page.dart';
import '../orders/orders_view.dart';
import '../settings/settings_view.dart';

enum FoodTab { dashboard, orders, foodHub, drivers, cities, activity, settings }

class _NavMeta {
  const _NavMeta(
    this.tab,
    this.label,
    this.icon,
    this.activeIcon, {
    this.shortLabel,
  });

  final FoodTab tab;
  final String label;
  final String? shortLabel;
  final IconData icon;
  final IconData activeIcon;

  String get shortText => shortLabel ?? label;
}

const List<_NavMeta> _allNav = [
  _NavMeta(FoodTab.dashboard, 'الرئيسية', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  _NavMeta(FoodTab.orders, 'طلبات شيزن', Icons.receipt_long_outlined, Icons.receipt_long_rounded, shortLabel: 'الطلبات'),
  _NavMeta(FoodTab.foodHub, 'شيزن فود', Icons.storefront_outlined, Icons.storefront_rounded, shortLabel: 'شيزن فود'),
  _NavMeta(FoodTab.drivers, 'السواقين', Icons.sports_motorsports_outlined, Icons.sports_motorsports_rounded),
  _NavMeta(FoodTab.cities, 'المدن والتوصيل', Icons.location_city_outlined, Icons.location_city_rounded, shortLabel: 'التوصيل'),
  _NavMeta(FoodTab.activity, 'سجل النشاط', Icons.history_rounded, Icons.history_rounded, shortLabel: 'النشاط'),
  _NavMeta(FoodTab.settings, 'الإعدادات', Icons.settings_outlined, Icons.settings_rounded),
];

/// «شيزن فود» تظهر للمدير العام ومدير شيزن فود فقط (قواعد Firestore تسمح
/// لهما بكتابة مستندات فود ومنتجات فود)، وبقية الأقسام متاحة دائماً.
List<_NavMeta> _navFor(bool canSeeFoodHub) => canSeeFoodHub
    ? _allNav
    : _allNav.where((n) => n.tab != FoodTab.foodHub).toList(growable: false);

String foodTabTitle(FoodTab tab) {
  for (final n in _allNav) {
    if (n.tab == tab) return n.label;
  }
  return '';
}

class FoodShell extends StatefulWidget {
  const FoodShell({super.key});

  @override
  State<FoodShell> createState() => _FoodShellState();
}

class _FoodShellState extends State<FoodShell> {
  FoodTab _tab = FoodTab.dashboard;

  void _go(FoodTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
  }

  Future<void> _refresh() async {
    final c = FoodScope.read(context);
    final err = await c.refresh();
    if (!mounted) return;
    if (err != null) {
      showChzSnack(context, '⚠️ $err', error: true);
    } else {
      showChzSnack(context, '✅ تم تحديث البيانات');
    }
  }

  Future<void> _logout() async {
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

  Widget _pageFor(FoodTab tab) {
    switch (tab) {
      case FoodTab.dashboard:
        return DashboardView(onNavigate: _go);
      case FoodTab.orders:
        return const OrdersView();
      case FoodTab.foodHub:
        return const FoodHubPage();
      case FoodTab.drivers:
        return const DriversView();
      case FoodTab.cities:
        return const CitiesView();
      case FoodTab.activity:
        return const ActivityView();
      case FoodTab.settings:
        return const SettingsView();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final narrow = MediaQuery.of(context).size.width < 900;
    final nav = _navFor(c.canManageFoodHub);
    final currentIdx = nav.indexWhere((n) => n.tab == _tab);
    final activeTab = currentIdx < 0 ? nav.first.tab : _tab;
    final badges = <FoodTab, int>{
      FoodTab.orders: c.pendingFoodOrders.where((o) => !o.isDispatched).length,
      FoodTab.drivers: c.drivers.length,
      FoodTab.cities: c.uncoveredCities.length,
    };

    final content = IndexedStack(
      index: currentIdx < 0 ? 0 : currentIdx,
      children: [for (final n in nav) _pageFor(n.tab)],
    );

    if (!narrow) {
      return Scaffold(
        backgroundColor: ChzColors.bg,
        body: Container(
          decoration: const BoxDecoration(gradient: ChzColors.scaffoldGradient),
          child: SafeArea(
            child: Row(
              children: [
                _Sidebar(
                  nav: nav,
                  current: activeTab,
                  badges: badges,
                  onSelect: _go,
                  onRefresh: _refresh,
                  onLogout: _logout,
                ),
                Expanded(child: content),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ChzColors.bg,
      body: Container(
        decoration: const BoxDecoration(gradient: ChzColors.scaffoldGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _MobileHeader(
                title: foodTabTitle(activeTab),
                subtitle: '${c.me?.name ?? 'إدارة التوصيل'} • ${c.me?.roleLabel ?? ''}',
                refreshing: c.refreshing,
                onRefresh: _refresh,
                onSettings: () => _go(FoodTab.settings),
              ),
              Expanded(child: content),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _MobileBottomBar(
        nav: nav,
        current: activeTab,
        badges: badges,
        onSelect: _go,
      ),
    );
  }
}

// ───────────────────────── sidebar (wide) ─────────────────────────

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.nav,
    required this.current,
    required this.badges,
    required this.onSelect,
    required this.onRefresh,
    required this.onLogout,
  });

  final List<_NavMeta> nav;
  final FoodTab current;
  final Map<FoodTab, int> badges;
  final void Function(FoodTab tab) onSelect;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final me = c.me;
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: ChzColors.layer.withValues(alpha: 0.84),
        border: const BorderDirectional(
          end: BorderSide(color: ChzColors.borderSoft),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Row(
              children: [
                const ChzLogo(size: 42, radius: 12, withShadow: true),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ChzGradientText(
                        'CHIZEN',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        'FOOD',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10,
                          letterSpacing: 5,
                          color: ChzColors.foodOrangeLight,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1, color: ChzColors.borderSoft),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: [
                for (final n in nav)
                  _SidebarItem(
                    meta: n,
                    active: current == n.tab,
                    badge: badges[n.tab] ?? 0,
                    onTap: () => onSelect(n.tab),
                  ),
                const SizedBox(height: 12),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x14FF7A00),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0x33FF7A00)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '💡 تذكير سريع',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: ChzColors.foodOrangeLight,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'حدّد سعر التوصيل للعميل من «المدن والتوصيل»، ثم عيّن سواقاً أو أكثر لكل منطقة مع مبلغ التوصيل الخاص بكل سواق.',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: ChzColors.violetSoft,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: ChzColors.darkGradient,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: ChzColors.borderSoft),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: ChzColors.foodOrange.withValues(alpha: 0.3),
                        child: Text(
                          initialOf(me?.name ?? 'م'),
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              me?.name ?? 'إدارة التوصيل',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              me?.roleLabel ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: ChzColors.foodOrangeLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GradientButton(
                        label: c.refreshing ? 'تحديث...' : 'تحديث',
                        icon: Icons.refresh_rounded,
                        gradient: ChzColors.foodGradient,
                        fontSize: 11.5,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        busy: c.refreshing,
                        onPressed: c.refreshing ? null : onRefresh,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ChzIconButton(
                      icon: Icons.logout_rounded,
                      tooltip: 'تسجيل الخروج',
                      color: ChzColors.redLight,
                      background: const Color(0x26EF4444),
                      borderColor: const Color(0x55EF4444),
                      onTap: onLogout,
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

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.meta,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  final _NavMeta meta;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: active ? ChzColors.foodGradient : null,
            color: active ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    active ? meta.activeIcon : meta.icon,
                    size: 19,
                    color: active ? Colors.white : ChzColors.violet,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      meta.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                        color: active ? Colors.white : ChzColors.violetSoft,
                      ),
                    ),
                  ),
                  if (badge > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: 0.25)
                            : const Color(0x33FF7A00),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: active ? Colors.white : ChzColors.foodOrangeLight,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── mobile chrome ─────────────────────────

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({
    required this.title,
    required this.subtitle,
    required this.refreshing,
    required this.onRefresh,
    required this.onSettings,
  });

  final String title;
  final String subtitle;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: ChzColors.layer.withValues(alpha: 0.78),
        border: const Border(bottom: BorderSide(color: ChzColors.borderSoft)),
      ),
      child: Row(
        children: [
          const ChzLogo(size: 38, radius: 11),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                Text(
                  subtitle,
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
          if (refreshing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(strokeWidth: 2, color: ChzColors.foodOrange),
              ),
            )
          else
            ChzIconButton(
              icon: Icons.refresh_rounded,
              tooltip: 'تحديث',
              color: ChzColors.foodOrangeLight,
              background: const Color(0x26FF7A00),
              borderColor: const Color(0x55FF7A00),
              onTap: onRefresh,
            ),
          const SizedBox(width: 6),
          ChzIconButton(
            icon: Icons.settings_outlined,
            tooltip: 'الإعدادات',
            onTap: onSettings,
          ),
        ],
      ),
    );
  }
}

class _MobileBottomBar extends StatelessWidget {
  const _MobileBottomBar({
    required this.nav,
    required this.current,
    required this.badges,
    required this.onSelect,
  });

  final List<_NavMeta> nav;
  final FoodTab current;
  final Map<FoodTab, int> badges;
  final void Function(FoodTab tab) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ChzColors.layer,
        border: const Border(top: BorderSide(color: ChzColors.borderSoft)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (final n in nav)
                Expanded(
                  child: _BottomItem(
                    meta: n,
                    active: current == n.tab,
                    badge: badges[n.tab] ?? 0,
                    onTap: () => onSelect(n.tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.meta,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  final _NavMeta meta;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 42,
                height: 28,
                decoration: BoxDecoration(
                  gradient: active ? ChzColors.foodGradient : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  active ? meta.activeIcon : meta.icon,
                  size: 18,
                  color: active ? Colors.white : ChzColors.violet,
                ),
              ),
              if (badge > 0)
                Positioned(
                  top: -5,
                  left: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: ChzColors.foodRose,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ChzColors.layer, width: 1.5),
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            meta.shortText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 9.5,
              fontWeight: active ? FontWeight.w900 : FontWeight.w700,
              color: active ? Colors.white : ChzColors.violet,
            ),
          ),
        ],
      ),
    );
  }
}
