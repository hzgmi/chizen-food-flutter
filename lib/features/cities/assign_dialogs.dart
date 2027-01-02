import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';

const TextStyle _dlgInputStyle = TextStyle(
  fontFamily: 'Tajawal',
  fontSize: 13.5,
  fontWeight: FontWeight.w700,
  color: Colors.white,
);

InputDecoration _amountDecoration({String? hint, String label = 'المبلغ (ر.ي)', String icon = '💵'}) {
  return chzInput(
    hint: hint ?? '0',
    label: label,
    prefixIcon: Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
      child: Text(icon, style: const TextStyle(fontSize: 16)),
    ),
  );
}

double? _parseAmount(String raw) {
  final t = raw.trim().replaceAll(',', '');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v.isNaN || v.isInfinite) return null;
  return v;
}

String _storeCity(Map<String, dynamic> m) {
  final direct = asText(m['city'] ?? m['area'] ?? m['zone']).trim();
  if (direct.isNotEmpty) return direct;
  final addr = asText(m['address']).trim();
  for (final sep in const ['—', '–', '-', '|']) {
    final i = addr.indexOf(sep);
    if (i > 0) {
      final tail = addr.substring(i + sep.length).trim();
      if (tail.isNotEmpty) return tail;
    }
  }
  return '';
}

String _computeStoreId(Map<String, dynamic> m, int index) {
  final id = asText(m['id']).trim();
  if (id.isNotEmpty) return id;
  final name = asText(m['name']).trim();
  return name.isNotEmpty ? 'store_${name}_$index' : 'store_$index';
}

String _storeName(Map<String, dynamic> m) => asText(m['name']).trim();

List<Map<String, dynamic>> _extractRestaurants(Map<String, dynamic> raw) {
  final list = raw['list'];
  if (list is! List) return const <Map<String, dynamic>>[];
  final out = <Map<String, dynamic>>[];
  for (final item in list) {
    if (item is Map) {
      final m = Map<String, dynamic>.from(item);
      final active = m['active'];
      if (active is bool && !active) continue;
      final name = _storeName(m);
      if (name.isEmpty) continue;
      out.add(m);
    }
  }
  return out;
}

class _QuickAmounts extends StatelessWidget {
  const _QuickAmounts({required this.values, required this.onPick, this.extraLabel, this.extraValue});
  final List<int> values;
  final void Function(num value) onPick;
  final String? extraLabel;
  final num? extraValue;
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 6, runSpacing: 6, children: [
      if (extraLabel != null && extraValue != null)
        _QuickChip(label: extraLabel!, onTap: () => onPick(extraValue!)),
      for (final v in values) _QuickChip(label: formatInt(v), onTap: () => onPick(v)),
    ]);
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});
  final String label; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x14FF7A00),
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0x44FF7A00))),
          child: Text(label, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11, fontWeight: FontWeight.w800, color: ChzColors.foodOrangeLight)),
        ),
      ),
    );
  }
}

class _DialogActions extends StatelessWidget {
  const _DialogActions({required this.confirmLabel, required this.onConfirm, this.busy = false});
  final String confirmLabel; final VoidCallback? onConfirm; final bool busy;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: GradientButton(label: confirmLabel, gradient: ChzColors.foodGradient, expand: true, busy: busy, padding: const EdgeInsets.symmetric(vertical: 12), onPressed: busy ? null : onConfirm)),
      const SizedBox(width: 8),
      TextButton(onPressed: busy ? null : () => Navigator.of(context).pop(), child: const Text('إلغاء', style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w700, color: ChzColors.violet))),
    ]);
  }
}

Widget _label(String t) => Text(t, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12, fontWeight: FontWeight.w700, color: ChzColors.violet));

Widget _dropdown<T>({required T? value, required List<DropdownMenuItem<T>> items, required ValueChanged<T?>? onChanged}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(color: ChzColors.fieldFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: ChzColors.border)),
    child: DropdownButtonHideUnderline(child: DropdownButton<T>(value: value, isExpanded: true, dropdownColor: const Color(0xFF1A1230), iconEnabledColor: ChzColors.foodOrangeLight, style: _dlgInputStyle, items: items, onChanged: onChanged)),
  );
}

// ───────────────────────── assign driver to city+restaurant ─────────────────────────

Future<void> showAddAssignmentDialog(BuildContext context, {required String cityName, String? initialStoreId}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final restaurants = _extractRestaurants(await c.loadConfig('food_restaurants'));
  if (!context.mounted) return;
  await showChzDialog<void>(context, title: 'تعيين سواق على مطعم في «$cityName»', child: _AddAssignmentForm(cityName: cityName, controller: c, messenger: messenger, restaurants: restaurants, initialStoreId: initialStoreId));
}

class _AddAssignmentForm extends StatefulWidget {
  const _AddAssignmentForm({required this.cityName, required this.controller, required this.messenger, required this.restaurants, this.initialStoreId});
  final String cityName; final FoodController controller; final ScaffoldMessengerState? messenger; final List<Map<String, dynamic>> restaurants; final String? initialStoreId;
  @override State<_AddAssignmentForm> createState() => _AddAssignmentFormState();
}

class _AddAssignmentFormState extends State<_AddAssignmentForm> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _customerFee = TextEditingController();
  String? _driverId;
  String? _storeId;
  String? _error;
  bool _saving = false;

  List<Map<String, dynamic>> get _cityStores {
    final out = <Map<String, dynamic>>[];
    for (final m in widget.restaurants) {
      final city = _storeCity(m);
      if (city.isEmpty || city == widget.cityName || city == 'عدن') out.add(m);
    }
    return out.isEmpty ? widget.restaurants : out;
  }

  @override
  void initState() {
    super.initState();
    final stores = _cityStores;
    if (stores.isNotEmpty) {
      final wanted = widget.initialStoreId;
      Map<String, dynamic>? picked;
      for (var i = 0; i < stores.length; i++) {
        if (_storeIdOf(stores[i], i) == wanted) { picked = stores[i]; break; }
      }
      picked ??= stores.first;
      final idx = stores.indexOf(picked);
      _storeId = _storeIdOf(picked, idx >= 0 ? idx : 0);
    }
    _syncForSelection();
  }

  String _storeIdOf(Map<String, dynamic> m, int index) => _computeStoreId(m, index);

  void _syncForSelection() {
    final c = widget.controller;
    final storeId = _storeId;
    final assigned = storeId == null ? <String>{} : c.storeAssignmentsFor(widget.cityName, storeId).map((a) => a.driverId).toSet();
    final available = c.drivers.where((d) => !assigned.contains(d.id)).toList()..sort((a, b) { if (a.active != b.active) return a.active ? -1 : 1; return a.name.compareTo(b.name); });
    _driverId = available.isNotEmpty ? available.first.id : null;
    final city = c.cityByName(widget.cityName);
    final storeFee = (storeId == null) ? null : c.storeFeeFor(widget.cityName, storeId);
    final fee = storeFee ?? city?.fee ?? 0;
    _customerFee.text = formatAmount(fee);
    _amount.text = formatAmount(fee);
  }

  @override
  void dispose() { _amount.dispose(); _customerFee.dispose(); super.dispose(); }

  Future<void> _save() async {
    final c = widget.controller;
    final driverId = _driverId;
    final storeId = _storeId;
    if (storeId == null || storeId.isEmpty) { setState(() => _error = 'اختر المطعم أولاً'); return; }
    if (driverId == null) { setState(() => _error = 'اختر السواق أولاً'); return; }
    final amt = _parseAmount(_amount.text);
    if (amt == null || amt < 0) { setState(() => _error = 'أدخل مبلغ السواق بشكل صحيح'); return; }
    final fee = _parseAmount(_customerFee.text);
    if (fee == null || fee < 0) { setState(() => _error = 'أدخل سعر التوصيل للعميل بشكل صحيح'); return; }
    final stores = _cityStores;
    String storeName = 'مطعم';
    for (var i = 0; i < stores.length; i++) { final m = stores[i]; if (_storeIdOf(m, i) == storeId) { storeName = _storeName(m); break; } }
    setState(() { _saving = true; _error = null; });
    final res = await c.assignDriverToStore(city: widget.cityName, storeId: storeId, storeName: storeName, driverId: driverId, amount: amt, customerFee: fee);
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعيين'}');
    } else {
      setState(() { _saving = false; _error = res.error; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final stores = _cityStores;
    final selectedStoreId = (stores.any((m) => _storeIdOf(m, stores.indexOf(m)) == _storeId)) ? _storeId : (stores.isNotEmpty ? _storeIdOf(stores.first, 0) : null);
    final assigned = selectedStoreId == null ? <String>{} : c.storeAssignmentsFor(widget.cityName, selectedStoreId).map((a) => a.driverId).toSet();
    final available = c.drivers.where((d) => !assigned.contains(d.id)).toList()..sort((a, b) { if (a.active != b.active) return a.active ? -1 : 1; return a.name.compareTo(b.name); });
    final selectedDriverId = (_driverId != null && available.any((d) => d.id == _driverId)) ? _driverId : (available.isNotEmpty ? available.first.id : null);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) InlineError(text: _error!),
      _label('المطعم (داخل ${widget.cityName})'),
      const SizedBox(height: 6),
      _dropdown<String>(
        value: selectedStoreId,
        items: [for (var i = 0; i < stores.length; i++) DropdownMenuItem<String>(value: _storeIdOf(stores[i], i), child: Text(_storeName(stores[i]).isEmpty ? 'مطعم' : _storeName(stores[i]), maxLines: 1, overflow: TextOverflow.ellipsis, style: _dlgInputStyle))],
        onChanged: _saving ? null : (v) { setState(() { _storeId = v; _syncForSelection(); }); },
      ),
      const SizedBox(height: 10),
      _label('السواق'),
      const SizedBox(height: 6),
      if (available.isEmpty)
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0x14F59E0B), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x44F59E0B))), child: const Text('لا يوجد سواق متاح لهذا المطعم (الكل معيّنون أو لا يوجد سواقون).', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, color: ChzColors.amberLight, height: 1.5)))
      else
        _dropdown<String>(
          value: selectedDriverId,
          items: [for (final d in available) DropdownMenuItem<String>(value: d.id, child: Row(children: [Expanded(child: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _dlgInputStyle)), const SizedBox(width: 8), Text(d.active ? (d.phone.isEmpty ? 'نشط' : d.phone) : 'موقوف', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, fontWeight: FontWeight.w700, color: d.active ? ChzColors.violet : ChzColors.amberLight))]))],
          onChanged: _saving ? null : (v) => setState(() => _driverId = v),
        ),
      const SizedBox(height: 12),
      TextField(controller: _customerFee, enabled: !_saving, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, decoration: _amountDecoration(hint: 'مثال: 1500', label: 'سعر توصيل العميل لهذا المطعم (ر.ي)', icon: '🏷️')),
      const SizedBox(height: 8),
      TextField(controller: _amount, enabled: !_saving, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, onSubmitted: (_) => _save(), decoration: _amountDecoration(hint: 'مثال: 1500', label: 'مبلغ السواق لهذا المطعم (ر.ي)', icon: '💵')),
      const SizedBox(height: 8),
      const Text('يُحفظ سعر العميل لكل (مدينة + مطعم) ويُستخدم لحساب توصيل الطلب تلقائياً. مبلغ السواق هو أجره على نفس المدينة/المطعم.', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: ChzColors.violet, height: 1.5)),
      const SizedBox(height: 8),
      _QuickAmounts(values: const [1000, 1500, 2000, 2500, 3000], onPick: (v) => setState(() { _customerFee.text = formatAmount(v); _amount.text = formatAmount(v); })),
      const SizedBox(height: 16),
      _DialogActions(confirmLabel: 'حفظ التعيين', busy: _saving, onConfirm: available.isEmpty ? null : _save),
    ]);
  }
}

// ───────────────────────── assign specific driver to city+store (from driver card) ─────────────────────────

Future<void> showAssignDriverToCityDialog(BuildContext context, {required String driverId}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final restaurants = _extractRestaurants(await c.loadConfig('food_restaurants'));
  if (!context.mounted) return;
  await showChzDialog<void>(context, title: 'تعيين السواق على مدينة ومطعم', child: _AssignDriverCityForm(driverId: driverId, controller: c, messenger: messenger, restaurants: restaurants));
}

class _AssignDriverCityForm extends StatefulWidget {
  const _AssignDriverCityForm({required this.driverId, required this.controller, required this.messenger, required this.restaurants});
  final String driverId; final FoodController controller; final ScaffoldMessengerState? messenger; final List<Map<String, dynamic>> restaurants;
  @override State<_AssignDriverCityForm> createState() => _AssignDriverCityFormState();
}

class _AssignDriverCityFormState extends State<_AssignDriverCityForm> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _customerFee = TextEditingController();
  String? _cityName; String? _storeId; String? _error; bool _saving = false;

  @override
  void initState() {
    super.initState();
    final cities = widget.controller.cities;
    if (cities.isNotEmpty) { _cityName = cities.first.name; _customerFee.text = formatAmount(cities.first.fee); _amount.text = formatAmount(cities.first.fee); }
    _syncStore();
  }

  List<Map<String, dynamic>> get _storesForCity {
    final city = _cityName;
    final out = <Map<String, dynamic>>[];
    for (final m in widget.restaurants) { final sc = _storeCity(m); if (city == null || sc.isEmpty || sc == city || sc == 'عدن') out.add(m); }
    return out.isEmpty ? widget.restaurants : out;
  }

  void _syncStore() { final stores = _storesForCity; if (stores.isEmpty) { _storeId = null; return; } _storeId = _storeIdOf(stores.first, 0); _syncFees(); }
  void _syncFees() { final c = widget.controller; final city = _cityName; final storeId = _storeId; if (city == null) return; final cityInfo = c.cityByName(city); final storeFee = (storeId == null) ? null : c.storeFeeFor(city, storeId); final fee = storeFee ?? cityInfo?.fee ?? 0; _customerFee.text = formatAmount(fee); _amount.text = formatAmount(fee); }
  String _storeIdOf(Map<String, dynamic> m, int index) => _computeStoreId(m, index);
  @override void dispose() { _amount.dispose(); _customerFee.dispose(); super.dispose(); }

  Future<void> _save() async {
    final c = widget.controller; final city = _cityName; final storeId = _storeId;
    if (city == null) { setState(() => _error = 'اختر المدينة أولاً'); return; }
    if (storeId == null) { setState(() => _error = 'اختر المطعم أولاً'); return; }
    final amt = _parseAmount(_amount.text); if (amt == null || amt < 0) { setState(() => _error = 'أدخل مبلغ السواق بشكل صحيح'); return; }
    final fee = _parseAmount(_customerFee.text); if (fee == null || fee < 0) { setState(() => _error = 'أدخل سعر التوصيل للعميل بشكل صحيح'); return; }
    final stores = _storesForCity; String storeName = 'مطعم'; for (var i = 0; i < stores.length; i++) { final m = stores[i]; if (_storeIdOf(m, i) == storeId) { storeName = _storeName(m); break; } }
    setState(() { _saving = true; _error = null; });
    final res = await c.assignDriverToStore(city: city, storeId: storeId, storeName: storeName, driverId: widget.driverId, amount: amt, customerFee: fee);
    if (!mounted) return;
    if (res.isOk) { Navigator.of(context).pop(); if (widget.messenger != null) showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعيين'}'); }
    else { setState(() { _saving = false; _error = res.error; }); }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final driver = c.driverById(widget.driverId);
    if (driver == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SectionEmpty(icon: '🔍', text: 'السواق غير موجود — ربما حُذف من جهاز آخر.'), const SizedBox(height: 12), _DialogActions(confirmLabel: 'حسناً', onConfirm: () => Navigator.of(context).pop())]);
    }
    final cities = c.cities; final stores = _storesForCity;
    final selectedCity = (_cityName != null && cities.any((x) => x.name == _cityName)) ? _cityName : (cities.isNotEmpty ? cities.first.name : null);
    final selectedStore = (stores.any((m) => _storeIdOf(m, stores.indexOf(m)) == _storeId)) ? _storeId : (stores.isNotEmpty ? _storeIdOf(stores.first, 0) : null);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) InlineError(text: _error!),
      Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: const Color(0x14FF7A00), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x33FF7A00))), child: Row(children: [const Text('🧑‍🍳', style: TextStyle(fontSize: 18)), const SizedBox(width: 8), Expanded(child: Text(driver.name, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white))), if (!driver.active) const ToneBadge(label: 'موقوف', tone: 'amber')])),
      const SizedBox(height: 12),
      _label('المدينة / المنطقة'), const SizedBox(height: 6),
      _dropdown<String>(value: selectedCity, items: [for (final ci in cities) DropdownMenuItem<String>(value: ci.name, child: Text('${ci.icon} ${ci.name}', style: _dlgInputStyle))], onChanged: _saving ? null : (v) { setState(() { _cityName = v; _syncStore(); }); }),
      const SizedBox(height: 10),
      _label('المطعم'), const SizedBox(height: 6),
      _dropdown<String>(value: selectedStore, items: [for (var i = 0; i < stores.length; i++) DropdownMenuItem<String>(value: _storeIdOf(stores[i], i), child: Text(_storeName(stores[i]), maxLines: 1, overflow: TextOverflow.ellipsis, style: _dlgInputStyle))], onChanged: _saving ? null : (v) { setState(() { _storeId = v; _syncFees(); }); }),
      const SizedBox(height: 12),
      TextField(controller: _customerFee, enabled: !_saving, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, decoration: _amountDecoration(hint: '1500', label: 'سعر توصيل العميل (هذه المدينة/المطعم)', icon: '🏷️')),
      const SizedBox(height: 8),
      TextField(controller: _amount, enabled: !_saving, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, onSubmitted: (_) => _save(), decoration: _amountDecoration(hint: '1500', label: 'مبلغ السواق (هذه المدينة/المطعم)', icon: '💵')),
      const SizedBox(height: 8),
      _QuickAmounts(values: const [1000, 1500, 2000, 2500, 3000], onPick: (v) => setState(() { _customerFee.text = formatAmount(v); _amount.text = formatAmount(v); })),
      const SizedBox(height: 16),
      _DialogActions(confirmLabel: 'حفظ التعيين', busy: _saving, onConfirm: _save),
    ]);
  }
}

// ───────────────────────── edit assignment amount ─────────────────────────

Future<void> showEditAssignmentDialog(BuildContext context, {required String cityName, required String driverId, String storeId = '', String storeName = ''}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(context, title: 'تعديل مبلغ التوصيل', child: _EditAmountForm(cityName: cityName, driverId: driverId, storeId: storeId, storeName: storeName, controller: c, messenger: messenger));
}

class _EditAmountForm extends StatefulWidget {
  const _EditAmountForm({required this.cityName, required this.driverId, required this.storeId, required this.storeName, required this.controller, required this.messenger});
  final String cityName; final String driverId; final String storeId; final String storeName; final FoodController controller; final ScaffoldMessengerState? messenger;
  @override State<_EditAmountForm> createState() => _EditAmountFormState();
}
class _EditAmountFormState extends State<_EditAmountForm> {
  final TextEditingController _amount = TextEditingController(); String? _error; bool _saving = false;
  @override void initState() { super.initState(); final list = widget.storeId.trim().isNotEmpty ? widget.controller.storeAssignmentsFor(widget.cityName, widget.storeId) : widget.controller.assignmentsFor(widget.cityName); final match = list.where((a) => a.driverId == widget.driverId).toList(); if (match.isNotEmpty) _amount.text = formatAmount(match.first.amount); }
  @override void dispose() { _amount.dispose(); super.dispose(); }
  Future<void> _save() async {
    final amt = _parseAmount(_amount.text); if (amt == null || amt < 0) { setState(() => _error = 'أدخل مبلغ توصيل صحيحاً (مثال: 1500)'); return; }
    setState(() { _saving = true; _error = null; });
    final res = widget.storeId.trim().isNotEmpty
        ? await widget.controller.updateStoreAssignmentAmount(city: widget.cityName, storeId: widget.storeId, storeName: widget.storeName, driverId: widget.driverId, amount: amt)
        : await widget.controller.updateAssignmentAmount(city: widget.cityName, driverId: widget.driverId, amount: amt);
    if (!mounted) return;
    if (res.isOk) { Navigator.of(context).pop(); if (widget.messenger != null) showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعديل'}'); }
    else { setState(() { _saving = false; _error = res.error; }); }
  }
  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context); final driver = c.driverById(widget.driverId); final city = c.cityByName(widget.cityName);
    final place = widget.storeName.trim().isNotEmpty ? '${widget.storeName} · ${widget.cityName}' : widget.cityName;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) InlineError(text: _error!),
      Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: const Color(0x14FF7A00), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x33FF7A00))), child: Row(children: [Text(city?.icon ?? '📍', style: const TextStyle(fontSize: 18)), const SizedBox(width: 8), Expanded(child: Text('${driver?.name ?? 'السواق'} · $place', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)))])),
      const SizedBox(height: 12),
      TextField(controller: _amount, enabled: !_saving, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, onSubmitted: (_) => _save(), decoration: _amountDecoration(hint: 'مثال: 1500', label: 'مبلغ السواق (ر.ي)')),
      const SizedBox(height: 8),
      _QuickAmounts(values: const [1000, 1500, 2000, 2500, 3000], onPick: (v) => setState(() => _amount.text = formatAmount(v))),
      const SizedBox(height: 16),
      _DialogActions(confirmLabel: 'حفظ المبلغ', busy: _saving, onConfirm: _save),
    ]);
  }
}

// ───────────────────────── edit store customer fee ─────────────────────────

Future<void> showEditStoreFeeDialog(BuildContext context, {required String cityName, required String storeId, required String storeName}) async {
  final c = FoodScope.read(context); final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(context, title: 'سعر توصيل المطعم للعميل', child: _EditStoreFeeForm(cityName: cityName, storeId: storeId, storeName: storeName, controller: c, messenger: messenger));
}
class _EditStoreFeeForm extends StatefulWidget {
  const _EditStoreFeeForm({required this.cityName, required this.storeId, required this.storeName, required this.controller, required this.messenger});
  final String cityName; final String storeId; final String storeName; final FoodController controller; final ScaffoldMessengerState? messenger;
  @override State<_EditStoreFeeForm> createState() => _EditStoreFeeFormState();
}
class _EditStoreFeeFormState extends State<_EditStoreFeeForm> {
  final TextEditingController _fee = TextEditingController(); String? _error; bool _saving = false;
  @override void initState() { super.initState(); final city = widget.controller.cityByName(widget.cityName); final v = widget.controller.storeFeeFor(widget.cityName, widget.storeId) ?? city?.fee ?? 0; _fee.text = formatAmount(v); }
  @override void dispose() { _fee.dispose(); super.dispose(); }
  Future<void> _save() async {
    final val = _parseAmount(_fee.text); if (val == null || val < 0) { setState(() => _error = 'أدخل سعر توصيل صحيحاً (مثال: 1500)'); return; }
    setState(() { _saving = true; _error = null; });
    final res = await widget.controller.updateStoreFee(city: widget.cityName, storeId: widget.storeId, storeName: widget.storeName, newFee: val);
    if (!mounted) return;
    if (res.isOk) { Navigator.of(context).pop(); if (widget.messenger != null) showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التحديث'}'); }
    else { setState(() { _saving = false; _error = res.error; }); }
  }
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) InlineError(text: _error!),
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0x14FF7A00), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x33FF7A00))), child: Text('${widget.storeName} — ${widget.cityName}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white))),
      const SizedBox(height: 12),
      TextField(controller: _fee, enabled: !_saving, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, onSubmitted: (_) => _save(), decoration: _amountDecoration(hint: 'مثال: 1500', label: 'سعر توصيل العميل (ر.ي)', icon: '🏷️')),
      const SizedBox(height: 8),
      const Text('هذا السعر يُحفظ لكل (مدينة + مطعم) ويُستخدم لحساب توصيل طلب العميل تلقائياً.', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: ChzColors.violet, height: 1.5)),
      const SizedBox(height: 8),
      _QuickAmounts(values: const [1000, 1500, 2000, 2500, 3000, 4000], onPick: (v) => setState(() => _fee.text = formatAmount(v))),
      const SizedBox(height: 16),
      _DialogActions(confirmLabel: 'حفظ السعر', busy: _saving, onConfirm: _save),
    ]);
  }
}

// ───────────────────────── edit city customer fee (legacy) ─────────────────────────

Future<void> showEditCityFeeDialog(BuildContext context, {required String cityName}) async {
  final c = FoodScope.read(context); final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(context, title: 'سعر توصيل المنطقة للعميل', child: _EditCityFeeForm(cityName: cityName, controller: c, messenger: messenger));
}
class _EditCityFeeForm extends StatefulWidget {
  const _EditCityFeeForm({required this.cityName, required this.controller, required this.messenger});
  final String cityName; final FoodController controller; final ScaffoldMessengerState? messenger;
  @override State<_EditCityFeeForm> createState() => _EditCityFeeFormState();
}
class _EditCityFeeFormState extends State<_EditCityFeeForm> {
  final TextEditingController _fee = TextEditingController(); String? _error; bool _saving = false;
  @override void initState() { super.initState(); final city = widget.controller.cityByName(widget.cityName); if (city != null) _fee.text = formatAmount(city.fee); }
  @override void dispose() { _fee.dispose(); super.dispose(); }
  Future<void> _save() async {
    final val = _parseAmount(_fee.text); if (val == null || val < 0) { setState(() => _error = 'أدخل سعر توصيل صحيحاً (مثال: 1500)'); return; }
    if (val > 1000000) { setState(() => _error = 'السعر كبير جداً — تأكد من المبلغ'); return; }
    setState(() { _saving = true; _error = null; });
    final res = await widget.controller.updateCityFee(city: widget.cityName, newFee: val);
    if (!mounted) return;
    if (res.isOk) { Navigator.of(context).pop(); if (widget.messenger != null) showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التحديث'}'); }
    else { setState(() { _saving = false; _error = res.error; }); }
  }
  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context); final city = c.cityByName(widget.cityName);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) InlineError(text: _error!),
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0x14FF7A00), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x33FF7A00))), child: Row(children: [Text(city?.icon ?? '📍', style: const TextStyle(fontSize: 22)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.cityName, style: const TextStyle(fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 2), Text('السعر الحالي للعميل: ${formatMoney(city?.fee ?? 0)}', style: const TextStyle(fontFamily: 'Tajawal', fontSize: 11.5, fontWeight: FontWeight.w700, color: ChzColors.foodOrangeLight))]))])),
      const SizedBox(height: 12),
      TextField(controller: _fee, enabled: !_saving, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))], style: _dlgInputStyle, onSubmitted: (_) => _save(), decoration: _amountDecoration(hint: 'مثال: 1500')),
      const SizedBox(height: 8),
      const Text('سعر افتراضي للمنطقة (يُستخدم فقط عند عدم وجود سعر خاص بالمطعم). لتسعير دقيق اختر المطعم من شاشة التعيين.', style: TextStyle(fontFamily: 'Tajawal', fontSize: 11, color: ChzColors.violet, height: 1.55)),
      const SizedBox(height: 8),
      _QuickAmounts(values: const [1000, 1500, 2000, 2500, 3000, 4000], onPick: (v) => setState(() => _fee.text = formatAmount(v))),
      const SizedBox(height: 16),
      _DialogActions(confirmLabel: 'حفظ السعر', busy: _saving, onConfirm: _save),
    ]);
  }
}
