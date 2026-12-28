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

InputDecoration _amountDecoration({String? hint}) {
  return chzInput(
    hint: hint ?? '0',
    label: 'المبلغ (ر.ي)',
    prefixIcon: const Padding(
      padding: EdgeInsetsDirectional.only(start: 12, end: 6),
      child: Text('💵', style: TextStyle(fontSize: 16)),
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

/// شريط اقتراحات مبالغ سريعة.
class _QuickAmounts extends StatelessWidget {
  const _QuickAmounts({
    required this.values,
    required this.onPick,
    this.extraLabel,
    this.extraValue,
  });

  final List<int> values;
  final void Function(num value) onPick;
  final String? extraLabel;
  final num? extraValue;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (extraLabel != null && extraValue != null)
          _QuickChip(label: extraLabel!, onTap: () => onPick(extraValue!)),
        for (final v in values)
          _QuickChip(label: formatInt(v), onTap: () => onPick(v)),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x44FF7A00)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: ChzColors.foodOrangeLight,
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogActions extends StatelessWidget {
  const _DialogActions({
    required this.confirmLabel,
    required this.onConfirm,
    this.busy = false,
  });

  final String confirmLabel;
  final VoidCallback? onConfirm;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GradientButton(
            label: confirmLabel,
            gradient: ChzColors.foodGradient,
            expand: true,
            busy: busy,
            padding: const EdgeInsets.symmetric(vertical: 12),
            onPressed: busy ? null : onConfirm,
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'إلغاء',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ChzColors.violet,
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── assign driver to city ─────────────────────────

/// إضافة تعيين سواق على مدينة معيّنة بمبلغ توصيل خاص به.
Future<void> showAddAssignmentDialog(
  BuildContext context, {
  required String cityName,
}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(
    context,
    title: 'تعيين سواق على منطقة «$cityName»',
    child: _AddAssignmentForm(cityName: cityName, controller: c, messenger: messenger),
  );
}

class _AddAssignmentForm extends StatefulWidget {
  const _AddAssignmentForm({
    required this.cityName,
    required this.controller,
    required this.messenger,
  });

  final String cityName;
  final FoodController controller;
  final ScaffoldMessengerState? messenger;

  @override
  State<_AddAssignmentForm> createState() => _AddAssignmentFormState();
}

class _AddAssignmentFormState extends State<_AddAssignmentForm> {
  final TextEditingController _amount = TextEditingController();
  String? _driverId;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final assigned = widget.controller
        .assignmentsFor(widget.cityName)
        .map((a) => a.driverId)
        .toSet();
    final available = widget.controller.drivers
        .where((d) => !assigned.contains(d.id))
        .toList()
      ..sort((a, b) {
        if (a.active != b.active) return a.active ? -1 : 1;
        return a.name.compareTo(b.name);
      });
    if (available.isNotEmpty) _driverId = available.first.id;
    final city = widget.controller.cityByName(widget.cityName);
    if (city != null) _amount.text = formatInt(city.fee);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = widget.controller;
    final driverId = _driverId;
    if (driverId == null) {
      setState(() => _error = 'اختر السواق أولاً');
      return;
    }
    final amt = _parseAmount(_amount.text);
    if (amt == null || amt < 0) {
      setState(() => _error = 'أدخل مبلغ توصيل صحيحاً (مثال: 1500)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await c.assignDriver(
      city: widget.cityName,
      driverId: driverId,
      amount: amt,
    );
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعيين'}');
      }
    } else {
      setState(() {
        _saving = false;
        _error = res.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final assigned = c.assignmentsFor(widget.cityName).map((a) => a.driverId).toSet();
    final available = c.drivers.where((d) => !assigned.contains(d.id)).toList()
      ..sort((a, b) {
        if (a.active != b.active) return a.active ? -1 : 1;
        return a.name.compareTo(b.name);
      });
    final city = c.cityByName(widget.cityName);

    if (available.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c.drivers.isEmpty)
            const SectionEmpty(
              icon: '🧑‍🍳',
              text: 'لا يوجد سواقون بعد. أضف سواقين أو استورد المندوبين الحاليين من تبويب «السواقين» أولاً.',
            )
          else
            const SectionEmpty(
              icon: '✅',
              text: 'جميع السواقين المسجّلين معيّنون بالفعل على هذه المنطقة. يمكنك تعديل مبالغهم من القائمة.',
            ),
          const SizedBox(height: 12),
          _DialogActions(
            confirmLabel: 'حسناً',
            onConfirm: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    final selectedValid = _driverId != null && available.any((d) => d.id == _driverId);
    final selectedId = selectedValid ? _driverId : available.first.id;
    final fee = city?.fee ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        const Text(
          'السواق',
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: ChzColors.violet,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: ChzColors.fieldFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ChzColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedId,
              isExpanded: true,
              dropdownColor: const Color(0xFF1A1230),
              iconEnabledColor: ChzColors.foodOrangeLight,
              style: _dlgInputStyle,
              items: [
                for (final d in available)
                  DropdownMenuItem<String>(
                    value: d.id,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _dlgInputStyle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          d.active ? (d.phone.isEmpty ? 'نشط' : d.phone) : 'موقوف',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: d.active ? ChzColors.violet : ChzColors.amberLight,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: _saving ? null : (v) => setState(() => _driverId = v),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: _dlgInputStyle,
          onSubmitted: (_) => _save(),
          decoration: _amountDecoration(hint: 'مثال: ${formatInt(fee > 0 ? fee : 1500)}'),
        ),
        const SizedBox(height: 8),
        Text(
          fee > 0
              ? 'سعر توصيل المنطقة للعميل حالياً: ${formatMoney(fee)}. مبلغ السواق قد يختلف (حسب الاتفاق).'
              : 'مبلغ التوصيل الخاص بهذا السواق في هذه المنطقة (قد يختلف عن سعر العميل).',
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 11,
            color: ChzColors.violet,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        _QuickAmounts(
          values: const [1000, 1500, 2000, 2500, 3000],
          extraLabel: fee > 0 ? 'سعر المدينة (${formatInt(fee)})' : null,
          extraValue: fee > 0 ? fee : null,
          onPick: (v) => setState(() => _amount.text = formatAmount(v)),
        ),
        const SizedBox(height: 16),
        _DialogActions(
          confirmLabel: 'تعيين السواق',
          busy: _saving,
          onConfirm: _save,
        ),
      ],
    );
  }
}

// ───────────────────────── assign driver (from driver card) ─────────────────────────

/// تعيين سواق محدد على مدينة (يُفتح من بطاقة السواق).
Future<void> showAssignDriverToCityDialog(
  BuildContext context, {
  required String driverId,
}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(
    context,
    title: 'تعيين السواق على مدينة',
    child: _AssignDriverCityForm(
      driverId: driverId,
      controller: c,
      messenger: messenger,
    ),
  );
}

class _AssignDriverCityForm extends StatefulWidget {
  const _AssignDriverCityForm({
    required this.driverId,
    required this.controller,
    required this.messenger,
  });

  final String driverId;
  final FoodController controller;
  final ScaffoldMessengerState? messenger;

  @override
  State<_AssignDriverCityForm> createState() => _AssignDriverCityFormState();
}

class _AssignDriverCityFormState extends State<_AssignDriverCityForm> {
  final TextEditingController _amount = TextEditingController();
  String? _cityName;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    final available = _availableCities(c);
    if (available.isNotEmpty) {
      _cityName = available.first.name;
      _amount.text = formatInt(available.first.fee > 0 ? available.first.fee : 0);
    }
  }

  List<CityInfo> _availableCities(FoodController c) {
    final assigned = <String>{};
    for (final city in c.cities) {
      if (c.assignmentsFor(city.name).any((a) => a.driverId == widget.driverId)) {
        assigned.add(city.name);
      }
    }
    return c.cities.where((ci) => !assigned.contains(ci.name)).toList();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final c = widget.controller;
    final city = _cityName;
    if (city == null) {
      setState(() => _error = 'اختر المدينة أولاً');
      return;
    }
    final amt = _parseAmount(_amount.text);
    if (amt == null || amt < 0) {
      setState(() => _error = 'أدخل مبلغ توصيل صحيحاً (مثال: 1500)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await c.assignDriver(
      city: city,
      driverId: widget.driverId,
      amount: amt,
    );
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعيين'}');
      }
    } else {
      setState(() {
        _saving = false;
        _error = res.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final available = _availableCities(c);
    final driver = c.driverById(widget.driverId);

    if (driver == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionEmpty(icon: '🔍', text: 'السواق غير موجود — ربما حُذف من جهاز آخر.'),
          const SizedBox(height: 12),
          _DialogActions(
            confirmLabel: 'حسناً',
            onConfirm: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    if (available.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEmpty(
            icon: c.cities.isEmpty ? '🗺️' : '✅',
            text: c.cities.isEmpty
                ? 'لا توجد مناطق توصيل في إعدادات المتجر.'
                : 'السواق «${driver.name}» معيّن بالفعل على جميع مناطق عدن. يمكنك تعديل مبالغه من صفحة كل منطقة.',
          ),
          const SizedBox(height: 12),
          _DialogActions(
            confirmLabel: 'حسناً',
            onConfirm: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    final selectedCity = available.any((ci) => ci.name == _cityName)
        ? _cityName!
        : available.first.name;
    final fee = available.firstWhere((ci) => ci.name == selectedCity).fee;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0x14FF7A00),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x33FF7A00)),
          ),
          child: Row(
            children: [
              const Text('🧑‍🍳', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  driver.name,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              if (!driver.active)
                const ToneBadge(label: 'موقوف', tone: 'amber'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'المدينة / المنطقة',
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: ChzColors.violet,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: ChzColors.fieldFill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ChzColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedCity,
              isExpanded: true,
              dropdownColor: const Color(0xFF1A1230),
              iconEnabledColor: ChzColors.foodOrangeLight,
              style: _dlgInputStyle,
              items: [
                for (final ci in available)
                  DropdownMenuItem<String>(
                    value: ci.name,
                    child: Row(
                      children: [
                        Text(ci.icon, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            ci.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _dlgInputStyle,
                          ),
                        ),
                        Text(
                          'للعميل: ${formatMoney(ci.fee)}',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: ChzColors.violet,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (v) {
                      setState(() {
                        _cityName = v;
                        final ci = available.where((e) => e.name == v).toList();
                        if (ci.isNotEmpty) _amount.text = formatInt(ci.first.fee);
                      });
                    },
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: _dlgInputStyle,
          onSubmitted: (_) => _save(),
          decoration: _amountDecoration(hint: 'مثال: ${formatInt(fee > 0 ? fee : 1500)}'),
        ),
        const SizedBox(height: 8),
        Text(
          'سعر توصيل «$selectedCity» للعميل: ${formatMoney(fee)} — حدّد مبلغ السواق في هذه المدينة.',
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 11,
            color: ChzColors.violet,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        _QuickAmounts(
          values: const [1000, 1500, 2000, 2500, 3000],
          extraLabel: fee > 0 ? 'سعر المدينة (${formatInt(fee)})' : null,
          extraValue: fee > 0 ? fee : null,
          onPick: (v) => setState(() => _amount.text = formatAmount(v)),
        ),
        const SizedBox(height: 16),
        _DialogActions(
          confirmLabel: 'تعيين',
          busy: _saving,
          onConfirm: _save,
        ),
      ],
    );
  }
}

// ───────────────────────── edit assignment amount ─────────────────────────

Future<void> showEditAssignmentDialog(
  BuildContext context, {
  required String cityName,
  required String driverId,
}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(
    context,
    title: 'تعديل مبلغ التوصيل',
    child: _EditAmountForm(
      cityName: cityName,
      driverId: driverId,
      controller: c,
      messenger: messenger,
    ),
  );
}

class _EditAmountForm extends StatefulWidget {
  const _EditAmountForm({
    required this.cityName,
    required this.driverId,
    required this.controller,
    required this.messenger,
  });

  final String cityName;
  final String driverId;
  final FoodController controller;
  final ScaffoldMessengerState? messenger;

  @override
  State<_EditAmountForm> createState() => _EditAmountFormState();
}

class _EditAmountFormState extends State<_EditAmountForm> {
  final TextEditingController _amount = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final list = widget.controller.assignmentsFor(widget.cityName);
    final match = list.where((a) => a.driverId == widget.driverId).toList();
    if (match.isNotEmpty) _amount.text = formatAmount(match.first.amount);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amt = _parseAmount(_amount.text);
    if (amt == null || amt < 0) {
      setState(() => _error = 'أدخل مبلغ توصيل صحيحاً (مثال: 1500)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await widget.controller.updateAssignmentAmount(
      city: widget.cityName,
      driverId: widget.driverId,
      amount: amt,
    );
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التعديل'}');
      }
    } else {
      setState(() {
        _saving = false;
        _error = res.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final driver = c.driverById(widget.driverId);
    final city = c.cityByName(widget.cityName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0x14FF7A00),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x33FF7A00)),
          ),
          child: Row(
            children: [
              Text(city?.icon ?? '📍', style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${driver?.name ?? 'السواق'} · ${widget.cityName}',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          enabled: !_saving,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: _dlgInputStyle,
          onSubmitted: (_) => _save(),
          decoration: _amountDecoration(hint: 'مثال: 1500'),
        ),
        const SizedBox(height: 8),
        _QuickAmounts(
          values: const [1000, 1500, 2000, 2500, 3000],
          onPick: (v) => setState(() => _amount.text = formatAmount(v)),
        ),
        const SizedBox(height: 16),
        _DialogActions(
          confirmLabel: 'حفظ المبلغ',
          busy: _saving,
          onConfirm: _save,
        ),
      ],
    );
  }
}

// ───────────────────────── edit city customer fee ─────────────────────────

Future<void> showEditCityFeeDialog(
  BuildContext context, {
  required String cityName,
}) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(
    context,
    title: 'سعر توصيل المنطقة للعميل',
    child: _EditCityFeeForm(
      cityName: cityName,
      controller: c,
      messenger: messenger,
    ),
  );
}

class _EditCityFeeForm extends StatefulWidget {
  const _EditCityFeeForm({
    required this.cityName,
    required this.controller,
    required this.messenger,
  });

  final String cityName;
  final FoodController controller;
  final ScaffoldMessengerState? messenger;

  @override
  State<_EditCityFeeForm> createState() => _EditCityFeeFormState();
}

class _EditCityFeeFormState extends State<_EditCityFeeForm> {
  final TextEditingController _fee = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final city = widget.controller.cityByName(widget.cityName);
    if (city != null) _fee.text = formatAmount(city.fee);
  }

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final val = _parseAmount(_fee.text);
    if (val == null || val < 0) {
      setState(() => _error = 'أدخل سعر توصيل صحيحاً (مثال: 1500)');
      return;
    }
    if (val > 1000000) {
      setState(() => _error = 'السعر كبير جداً — تأكد من المبلغ');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await widget.controller.updateCityFee(
      city: widget.cityName,
      newFee: val,
    );
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم التحديث'}');
      }
    } else {
      setState(() {
        _saving = false;
        _error = res.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final city = c.cityByName(widget.cityName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0x14FF7A00),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x33FF7A00)),
          ),
          child: Row(
            children: [
              Text(city?.icon ?? '📍', style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.cityName,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'السعر الحالي للعميل: ${formatMoney(city?.fee ?? 0)}',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ChzColors.foodOrangeLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fee,
          enabled: !_saving,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          style: _dlgInputStyle,
          onSubmitted: (_) => _save(),
          decoration: _amountDecoration(hint: 'مثال: 1500'),
        ),
        const SizedBox(height: 8),
        const Text(
          'سيُحدَّث حقل foodShippingFee لهذه المنطقة في إعدادات المتجر (config/pickup_areas) ويظهر مباشرةً للعملاء عند إتمام طلب شيزن فود، دون التأثير على بقية المناطق أو مناطق التوصيل العادي.',
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 11,
            color: ChzColors.violet,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 8),
        _QuickAmounts(
          values: const [1000, 1500, 2000, 2500, 3000, 4000],
          onPick: (v) => setState(() => _fee.text = formatAmount(v)),
        ),
        const SizedBox(height: 16),
        _DialogActions(
          confirmLabel: 'حفظ السعر',
          busy: _saving,
          onConfirm: _save,
        ),
      ],
    );
  }
}
