import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../data/food_order_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';

class OrdersView extends StatefulWidget {
  const OrdersView({super.key});
  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final orders = c.foodOrders.where((o) {
      switch (_filter) {
        case 'pending':
          return !o.isDispatched && o.status != 'cancelled';
        case 'receipt':
          return o.needsPaymentVerification;
        case 'dispatched':
          return o.isDispatched;
        default:
          return true;
      }
    }).toList();

    return RefreshIndicator(
      color: ChzColors.foodOrange,
      onRefresh: c.refreshOrders,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PageHeader(
            title: '????? ???? ???',
            subtitle: '????? ??? ?????? ????? ?????? ?????? ???????? ?????? ???????',
            icon: '??',
            actions: [
              SoftActionButton(label: '?????', icon: Icons.refresh_rounded, color: ChzColors.foodOrangeLight, onTap: c.refreshOrders),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _FilterChip(label: '???? (${c.foodOrders.length})', active: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
            _FilterChip(label: '??????? ??????? (${c.pendingFoodOrders.where((o)=>!o.isDispatched).length})', active: _filter == 'pending', onTap: () => setState(() => _filter = 'pending')),
            _FilterChip(label: '??????? ????? ????? (${c.foodOrders.where((o)=>o.needsPaymentVerification).length})', active: _filter == 'receipt', onTap: () => setState(() => _filter = 'receipt')),
            _FilterChip(label: '?? ??????? (${c.foodOrders.where((o)=>o.isDispatched).length})', active: _filter == 'dispatched', onTap: () => setState(() => _filter = 'dispatched')),
          ]),
          const SizedBox(height: 14),
          if (c.loadingOrders && c.foodOrders.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: ChzColors.foodOrange)))
          else if (c.ordersError != null && c.foodOrders.isEmpty)
            ChzCard(child: SectionEmpty(icon: '??', text: c.ordersError!))
          else if (orders.isEmpty)
            const ChzCard(child: SectionEmpty(icon: '??', text: '?? ???? ????? ???? ??? ??????.'))
          else
            for (final o in orders) ...[
              _OrderCard(order: o),
              const SizedBox(height: 10),
            ],
        ]),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.active, required this.onTap});
  final String label; final bool active; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0x33FF7A00) : const Color(0x140A0825),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(999), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: active ? const Color(0x88FF7A00) : ChzColors.borderSoft)), child: Text(label, style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? ChzColors.foodOrangeLight : ChzColors.violetSoft)))),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final FoodOrder order;

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    return ChzCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('??? #${order.shortId}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 2),
            Text('${order.foodStoreName.isEmpty ? '???? ???? ???' : order.foodStoreName} ? ${order.area.isEmpty ? order.city : order.area}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: ChzColors.violetSoft)),
          ])),
          ToneBadge(label: order.stageLabel, tone: order.stageTone),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _InfoPill(icon: '??', text: order.customerName.isEmpty ? '????' : order.customerName),
          _InfoPill(icon: '??', text: order.customerPhone.isEmpty ? '?' : order.customerPhone),
          _InfoPill(icon: '??', text: formatMoney(order.total)),
          _InfoPill(icon: '??', text: '????? ${formatMoney(order.deliveryFee)}'),
          _InfoPill(icon: '??', text: '${order.itemCount} ???'),
          _InfoPill(icon: order.isCod ? '??' : '??', text: order.isCod ? '??? ??? ????????' : (order.isPaidVerified ? '????? ????' : '?????/???')),
        ]),
        if (order.address.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('?? ${order.address}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: ChzColors.violetSoft, height: 1.5)),
        ],
        if (order.items.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0x140A0825), borderRadius: BorderRadius.circular(12), border: Border.all(color: ChzColors.borderSoft)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('???????', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 6),
              for (final it in order.items.take(8))
                Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('? ${asText(it['name'])} ? ${asNum(it['qty']) <= 0 ? 1 : asNum(it['qty']).round()}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: ChzColors.violetSoft))),
              if (order.items.length > 8) Text('... ? ${order.items.length - 8} ????', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, color: ChzColors.violet)),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (order.receiptUrl.isNotEmpty)
            SoftActionButton(label: '??? ?????', icon: Icons.receipt_long_rounded, color: ChzColors.blueLight, onTap: () => _openUrl(context, order.receiptUrl)),
          if (order.mapUrl.isNotEmpty)
            SoftActionButton(label: '????? ??????', icon: Icons.map_rounded, color: ChzColors.greenLight, onTap: () => _openUrl(context, order.mapUrl)),
          if (order.customerPhone.isNotEmpty)
            SoftActionButton(label: '????? ???????', icon: Icons.call_rounded, color: ChzColors.tealLight, onTap: () => _openUrl(context, 'tel:${order.customerPhone}')),
          if (order.needsPaymentVerification)
            SoftActionButton(label: '????? ??? ?????', icon: Icons.verified_rounded, color: ChzColors.amberLight, background: const Color(0x26F59E0B), busy: c.isBusy('order_pay_${order.id}'), onTap: () => _confirmPayment(context, c, order)),
          if (!order.isDispatched && order.status != 'cancelled')
            GradientButton(label: '????? ????? ???????', icon: Icons.send_rounded, gradient: ChzColors.foodGradient, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), onPressed: c.isBusy('order_dispatch_${order.id}') ? null : () => _confirmAndDispatch(context, c, order)),
          if (order.isDispatched)
            SoftActionButton(label: '????? ????? ??????', icon: Icons.storefront_rounded, color: ChzColors.foodOrangeLight, onTap: () => _notifyRestaurant(context, c, order)),
        ]),
        if (order.deliveryMgrName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('?? ??????: ${order.deliveryMgrName} ${order.deliveryMgrPhone.isNotEmpty ? '(${order.deliveryMgrPhone})' : ''}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: ChzColors.greenLight, fontWeight: FontWeight.w700)),
        ],
      ]),
    );
  }

  static Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) { showChzSnack(context, '?????? ??? ????', error: true); return; }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showChzSnack(context, '???? ??? ??????', error: true);
  }

  static Future<void> _confirmPayment(BuildContext context, FoodController c, FoodOrder order) async {
    final ok = await showConfirmDialog(context, title: '????? ??? ?????', message: '?? ???? ????? ??? ????? ????? #${order.shortId}?', confirmLabel: '????? ?????');
    if (!ok || !context.mounted) return;
    final res = await c.confirmFoodOrderPayment(order.id);
    if (!context.mounted) return;
    showChzSnack(context, res.isOk ? '? ${res.message}' : '?? ${res.error}', error: !res.isOk);
  }

  static Future<void> _confirmAndDispatch(BuildContext context, FoodController c, FoodOrder order) async {
    final storeId = order.foodStoreId;
    final storeName = order.foodStoreName.isEmpty ? '??????' : order.foodStoreName;
    final city = order.area.isNotEmpty ? order.area : (order.city.isNotEmpty ? order.city : '???');
    DriverRecord? driver = storeId.isNotEmpty ? c.findDriverForStore(city: city, storeId: storeId) : null;
    driver ??= c.findDriverForStore(city: city, storeId: ''); // fallback legacy
    if (driver == null) {
      // let manager pick from active drivers
      driver = await _pickDriverDialog(context, c, city, storeName);
      if (driver == null || !context.mounted) return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '????? ????? ???????',
      message: '???? ????? ????? #${order.shortId} ??????? ?????? ?${driver.name}? ?????? ?????? ????? ???????? ??.\n\n??????: $storeName\n???????: $city\n??????: ${order.customerName}\n???????: ${order.address.isEmpty ? '?' : order.address}',
      confirmLabel: '????? ??????',
    );
    if (!ok || !context.mounted) return;
    final res = await c.confirmAndDispatchFoodOrder(orderId: order.id, driver: driver, storeName: storeName, city: city);
    if (!context.mounted) return;
    showChzSnack(context, res.isOk ? '? ${res.message}' : '?? ${res.error}', error: !res.isOk);
    if (res.isOk) {
      await _notifyRestaurant(context, c, order, storeNameOverride: storeName);
    }
  }

  static Future<DriverRecord?> _pickDriverDialog(BuildContext context, FoodController c, String city, String storeName) async {
    final active = c.activeDrivers;
    if (active.isEmpty) {
      showChzSnack(context, '?? ???? ?????? ?????. ??? ?????? ?????.', error: true);
      return null;
    }
    return showDialog<DriverRecord>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: ChzColors.cardTop,
          title: const Text('???? ??????', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w900, color: Colors.white)),
          content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('?? ??? ?????? ??? ???? ????? ?? $storeName ($city). ???? ??????:', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, color: ChzColors.violetSoft)),
            const SizedBox(height: 10),
            for (final d in active)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0x33FF7A00), child: Icon(Icons.person, color: ChzColors.foodOrangeLight)),
                title: Text(d.name, style: const TextStyle(fontFamily: 'Tajawal', color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text(d.phone.isEmpty ? '???? ????' : d.phone, style: const TextStyle(fontFamily: 'Tajawal', color: ChzColors.violetSoft, fontSize: 11)),
                onTap: () => Navigator.pop(ctx, d),
              ),
          ]))),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('?????', style: TextStyle(fontFamily: 'Tajawal', color: ChzColors.violet)))],
        ),
      ),
    );
  }

  static Future<void> _notifyRestaurant(BuildContext context, FoodController c, FoodOrder order, {String? storeNameOverride}) async {
    final storeName = storeNameOverride ?? (order.foodStoreName.isEmpty ? '??????' : order.foodStoreName);
    final mapUrl = order.mapUrl;
    final items = order.items.take(10).map((it) => '- ${asText(it['name'])} ? ${asNum(it['qty']) <= 0 ? 1 : asNum(it['qty']).round()}').join('\n');
    final msg = '??? ???? ?? ???? ???\n??? ?????: #${order.shortId}\n??????: $storeName\n??????: ${order.customerName}\n??????: ${order.customerPhone}\n???????: ${order.address}\n???????: ${order.area}\n${mapUrl.isNotEmpty ? '??????: $mapUrl\n' : ''}???????:\n$items\n????????: ${formatMoney(order.total)}\n\n???? ????? ?????.';

    // ???? ?????? ??? ???? ?????? ?? config
    String phone = '';
    try {
      final raw = await c.loadConfig('food_restaurants');
      final list = raw['list'];
      if (list is List) {
        for (final item in list) {
          if (item is! Map) continue;
          final m = asStringMap(item);
          final id = asText(m['id']).trim();
          final name = asText(m['name']).trim();
          if ((order.foodStoreId.isNotEmpty && id == order.foodStoreId) || (name.isNotEmpty && name == storeName)) {
            phone = asText(m['phone']).trim();
            break;
          }
        }
      }
    } catch (_) {}

    await c.markRestaurantNotified(orderId: order.id, storeName: storeName, message: msg);

    if (!context.mounted) return;
    if (phone.isNotEmpty) {
      final wa = Uri.parse('https://wa.me/${phone.replaceAll(RegExp(r'[^0-9+]'), '')}?text=${Uri.encodeComponent(msg)}');
      await launchUrl(wa, mode: LaunchMode.externalApplication);
    } else {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: ChzColors.cardTop,
            title: const Text('????? ????? ????? ??????', style: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w900, color: Colors.white)),
            content: SizedBox(width: 460, child: SingleChildScrollView(child: SelectableText(msg, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, color: ChzColors.violetSoft, height: 1.7)))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('?????', style: TextStyle(fontFamily: 'Tajawal', color: ChzColors.violet))),
            ],
          ),
        ),
      );
      if (context.mounted) showChzSnack(context, '?? ???? ??? ???? ?????? ?? ????????? ? ?? ??? ????? ??????? ?????? ??.', error: false);
    }
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});
  final String icon; final String text;
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), decoration: BoxDecoration(color: const Color(0x140A0825), borderRadius: BorderRadius.circular(999), border: Border.all(color: ChzColors.borderSoft)), child: Text('$icon $text', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 10.5, fontWeight: FontWeight.w700, color: ChzColors.violetSoft)));
  }
}
