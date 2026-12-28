import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';

/// نافذة إضافة / تعديل سواق. تُعيد `true` عند الحفظ بنجاح.
Future<bool?> showDriverFormDialog(BuildContext context, {DriverRecord? driver}) {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  return showChzDialog<bool>(
    context,
    title: driver == null ? 'إضافة سواق جديد' : 'تعديل بيانات السواق',
    maxWidth: 520,
    child: _DriverForm(controller: c, messenger: messenger, driver: driver),
  );
}

class _DriverForm extends StatefulWidget {
  const _DriverForm({required this.controller, required this.messenger, this.driver});

  final FoodController controller;
  final ScaffoldMessengerState? messenger;
  final DriverRecord? driver;

  @override
  State<_DriverForm> createState() => _DriverFormState();
}

class _DriverFormState extends State<_DriverForm> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _vehicle = TextEditingController();
  final TextEditingController _plate = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  String? _error;
  bool _saving = false;

  bool get _editing => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    if (d != null) {
      _name.text = d.name;
      _phone.text = d.phone;
      _vehicle.text = d.vehicle;
      _plate.text = d.plate;
      _notes.text = d.notes;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _vehicle.dispose();
    _plate.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'أدخل اسم السواق (حرفان على الأقل)');
      return;
    }
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7) {
      setState(() => _error = 'أدخل رقم هاتف صحيحاً للسواق (مثال: 770123456)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final c = widget.controller;
    final res = _editing
        ? await c.updateDriver(
            driverId: widget.driver!.id,
            name: name,
            phone: phone,
            vehicle: _vehicle.text,
            plate: _plate.text,
            notes: _notes.text,
          )
        : await c.addDriver(
            name: name,
            phone: phone,
            vehicle: _vehicle.text,
            plate: _plate.text,
            notes: _notes.text,
          );
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop(true);
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم الحفظ'}');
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) InlineError(text: _error!),
        TextField(
          controller: _name,
          enabled: !_saving,
          autofocus: !_editing,
          textInputAction: TextInputAction.next,
          style: chzInputStyle,
          decoration: chzInput(
            hint: 'مثال: أحمد محمد',
            label: 'اسم السواق *',
            prefixIcon: const Padding(
              padding: EdgeInsetsDirectional.only(start: 12, end: 6),
              child: Icon(Icons.person_outline_rounded,
                  color: ChzColors.foodOrangeLight, size: 19),
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _phone,
          enabled: !_saving,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))],
          style: chzInputStyle,
          decoration: chzInput(
            hint: '770123456',
            label: 'رقم الهاتف *',
            prefixIcon: const Padding(
              padding: EdgeInsetsDirectional.only(start: 12, end: 6),
              child: Icon(Icons.phone_iphone_rounded,
                  color: ChzColors.foodOrangeLight, size: 19),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _vehicle,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                style: chzInputStyle,
                decoration: chzInput(
                  hint: 'دراجة / سيارة / دباب',
                  label: 'نوع المركبة',
                  prefixIcon: const Padding(
                    padding: EdgeInsetsDirectional.only(start: 12, end: 6),
                    child: Icon(Icons.two_wheeler_rounded,
                        color: ChzColors.foodOrangeLight, size: 19),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _plate,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                style: chzInputStyle,
                decoration: chzInput(
                  hint: 'مثال: 12345',
                  label: 'رقم اللوحة',
                  prefixIcon: const Padding(
                    padding: EdgeInsetsDirectional.only(start: 12, end: 6),
                    child: Icon(Icons.badge_outlined,
                        color: ChzColors.foodOrangeLight, size: 19),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          enabled: !_saving,
          maxLines: 2,
          style: chzInputStyle,
          decoration: chzInput(
            hint: 'ملاحظات إضافية (اختياري)',
            label: 'ملاحظات',
            prefixIcon: const Padding(
              padding: EdgeInsetsDirectional.only(start: 12, end: 6),
              child: Icon(Icons.notes_rounded,
                  color: ChzColors.foodOrangeLight, size: 19),
            ),
          ),
        ),
        if (_editing && widget.driver!.imported) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0x1414B8A6),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0x3314B8A6)),
            ),
            child: Text(
              'هذا السواق مستورد من حسابات مندوبي التوصيل (delivery_mgr)'
              '${widget.driver!.email.isEmpty ? '' : ' — ${widget.driver!.email}'}. '
              'تعديل بياناته هنا لا يغيّر حسابه في تطبيق المندوب.',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11,
                color: ChzColors.violetSoft,
                height: 1.5,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GradientButton(
                label: _editing ? 'حفظ التعديلات' : 'إضافة السواق',
                icon: _editing ? Icons.save_rounded : Icons.person_add_alt_1_rounded,
                gradient: ChzColors.foodGradient,
                expand: true,
                busy: _saving,
                padding: const EdgeInsets.symmetric(vertical: 12),
                onPressed: _saving ? null : _save,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(false),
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
        ),
      ],
    );
  }
}
