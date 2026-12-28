import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/food_models.dart';
import '../../state/food_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/food_widgets.dart';

/// استيراد مندوبي التوصيل الحاليين (`delivery_mgr`) إلى قائمة سواقين شيزن فود.
Future<void> showImportDriversDialog(BuildContext context) async {
  final c = FoodScope.read(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  await showChzDialog<void>(
    context,
    title: 'استيراد مندوبي التوصيل الحاليين',
    maxWidth: 580,
    child: _ImportForm(controller: c, messenger: messenger),
  );
}

class _ImportForm extends StatefulWidget {
  const _ImportForm({required this.controller, required this.messenger});

  final FoodController controller;
  final ScaffoldMessengerState? messenger;

  @override
  State<_ImportForm> createState() => _ImportFormState();
}

class _ImportFormState extends State<_ImportForm> {
  Set<String> _selected = <String>{};
  String? _error;
  bool _loading = true;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await widget.controller.loadExistingUsers();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
      _selected = <String>{
        for (final u in widget.controller.existingUsers)
          if (!widget.controller.isExistingImported(u)) u.uid,
      };
    });
  }

  Future<void> _import() async {
    final c = widget.controller;
    final chosen = c.existingUsers
        .where((u) => _selected.contains(u.uid) && !c.isExistingImported(u))
        .toList();
    if (chosen.isEmpty) {
      setState(() => _error = 'حدّد مندوباً واحداً على الأقل للاستيراد');
      return;
    }
    setState(() {
      _importing = true;
      _error = null;
    });
    final res = await c.importDrivers(chosen);
    if (!mounted) return;
    if (res.isOk) {
      Navigator.of(context).pop();
      if (widget.messenger != null) {
        showChzMessengerSnack(widget.messenger!, '✅ ${res.message ?? 'تم الاستيراد'}');
      }
    } else {
      setState(() {
        _importing = false;
        _error = res.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FoodScope.of(context);
    final users = c.existingUsers;
    final fresh = users.where((u) => !c.isExistingImported(u)).toList();
    final freshSelected = fresh.where((u) => _selected.contains(u.uid)).length;
    final busy = _importing || c.loadingExisting || _loading;

    Widget body;
    if (c.loadingExisting || (_loading && !c.existingLoaded)) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            CircularProgressIndicator(color: ChzColors.foodOrange),
            SizedBox(height: 12),
            Text(
              'جاري جلب مندوبي التوصيل (delivery_mgr) من قاعدة CHIZEN...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ChzColors.violet,
              ),
            ),
          ],
        ),
      );
    } else if (users.isEmpty) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEmpty(
            icon: '🔍',
            text: _error ??
                'لا يوجد مندوبون مسجّلون بدور delivery_mgr في قاعدة البيانات حالياً.\nيمكنك إضافة السواقين يدوياً من زر «إضافة سواق».',
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: busy ? null : _load,
              icon: const Icon(Icons.refresh_rounded, size: 17, color: ChzColors.foodOrangeLight),
              label: const Text(
                'إعادة المحاولة',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ChzColors.foodOrangeLight,
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'المندوبون المتاحون: ${users.length} · الجدد: ${fresh.length}',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ChzColors.violetSoft,
                  ),
                ),
              ),
              TextButton(
                onPressed: busy || fresh.isEmpty
                    ? null
                    : () => setState(() {
                          if (freshSelected == fresh.length) {
                            _selected = <String>{};
                          } else {
                            _selected = {for (final u in fresh) u.uid};
                          }
                        }),
                child: Text(
                  freshSelected == fresh.length && fresh.isNotEmpty
                      ? 'إلغاء تحديد الكل'
                      : 'تحديد الكل',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: ChzColors.foodOrangeLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final u in users) _userRow(c, u, busy),
          const SizedBox(height: 6),
          const Text(
            'سيُضاف كل مندوب محدد إلى قائمة سواقين شيزن فود مع ربطه بحسابه (sourceUid). يمكنك بعدها تعيينه على أي منطقة وتحديد مبلغ توصيله.',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 11,
              color: ChzColors.violet,
              height: 1.55,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null && users.isNotEmpty) InlineError(text: _error!),
        body,
        if (users.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  label: freshSelected == 0
                      ? 'لا يوجد جدد للاستيراد'
                      : 'استيراد $freshSelected مندوب',
                  icon: Icons.download_rounded,
                  gradient: ChzColors.foodGradient,
                  expand: true,
                  busy: _importing,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onPressed: busy || freshSelected == 0 ? null : _import,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _importing ? null : () => Navigator.of(context).pop(),
                child: const Text(
                  'إغلاق',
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
      ],
    );
  }

  Widget _userRow(FoodController c, ExistingDeliveryUser u, bool busy) {
    final exists = c.isExistingImported(u);
    final checked = !exists && _selected.contains(u.uid);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: exists ? const Color(0x0F14B8A6) : const Color(0x141A1230),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: exists || busy
              ? null
              : () => setState(() {
                    if (_selected.contains(u.uid)) {
                      _selected.remove(u.uid);
                    } else {
                      _selected.add(u.uid);
                    }
                  }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: checked ? const Color(0x66FF7A00) : ChzColors.borderSoft,
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: exists ? true : checked,
                  onChanged: exists || busy
                      ? null
                      : (v) => setState(() {
                            if (v == true) {
                              _selected.add(u.uid);
                            } else {
                              _selected.remove(u.uid);
                            }
                          }),
                  activeColor: exists ? ChzColors.teal : ChzColors.foodOrange,
                  checkColor: Colors.white,
                  side: BorderSide(
                    color: exists ? ChzColors.teal : ChzColors.violet,
                    width: 1.4,
                  ),
                ),
                CircleAvatar(
                  radius: 17,
                  backgroundColor: (exists ? ChzColors.teal : ChzColors.foodOrange)
                      .withValues(alpha: 0.25),
                  child: Text(
                    initialOf(u.displayName),
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 12,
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
                        u.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        [
                          if (u.phone.isNotEmpty) u.phone,
                          if (u.email.isNotEmpty) u.email,
                        ].join(' · '),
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
                const SizedBox(width: 6),
                if (exists)
                  const ToneBadge(label: 'موجود مسبقاً', tone: 'teal', fontSize: 9.5)
                else
                  const MiniPill(
                    label: 'delivery_mgr',
                    color: ChzColors.foodOrangeLight,
                    background: Color(0x26FF7A00),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
