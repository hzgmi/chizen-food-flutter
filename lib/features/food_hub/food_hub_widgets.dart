import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../widgets/common.dart';

// ───────────────────────── helpers ─────────────────────────

String asString(dynamic v) {
  if (v == null) return '';
  if (v is String) return v;
  return v.toString();
}

/// يحوّل نصاً إلى رقم (يقبل الفواصل).
double moreNum(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v == null) return fallback;
  final s = v.toString().replaceAll(',', '').trim();
  if (s.isEmpty) return fallback;
  return double.tryParse(s) ?? fallback;
}

String moreText(dynamic v) => v == null ? '' : v.toString();

String moreFmtNum(num? n) {
  if (n == null) return '';
  final r = (n * 100).round() / 100;
  if (r == r.roundToDouble()) return r.round().toString();
  return r.toString();
}

// ───────────────────────── widgets ─────────────────────────

class MoreLoading extends StatelessWidget {
  const MoreLoading({super.key, this.label = 'جاري التحميل...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: ChzColors.violet),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ChzColors.violet,
            ),
          ),
        ],
      ),
    );
  }
}

class MoreActionButton extends StatelessWidget {
  const MoreActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = ChzColors.violetSoft,
    this.background = const Color(0x269B4DFF),
    this.borderColor = ChzColors.border,
    this.expand = false,
    this.busy = false,
    this.fontSize = 11.5,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final Color background;
  final Color borderColor;
  final bool expand;
  final bool busy;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final radius = BorderRadius.circular(9);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        else if (icon != null)
          Icon(icon, size: 14, color: color),
        if (busy || icon != null) const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
    final btn = Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: row,
        ),
      ),
    );
    final wrapped = Opacity(opacity: enabled || busy ? 1 : 0.5, child: btn);
    if (expand) return SizedBox(width: double.infinity, child: wrapped);
    return wrapped;
  }
}

class MoreFieldLabel extends StatelessWidget {
  const MoreFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5, top: 2),
      child: Text(text, style: chzFieldLabel),
    );
  }
}

class MoreEmpty extends StatelessWidget {
  const MoreEmpty({super.key, required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      text: text,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 12),
    );
  }
}

/// مربع إدخال نصي بسيط منسق.
class MoreInput extends StatelessWidget {
  const MoreInput({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.maxLines = 1,
    this.keyboardType,
    this.textDirection,
    this.obscure = false,
    this.inputFormatters,
    this.onChanged,
    this.note,
  });

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextDirection? textDirection;
  final bool obscure;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) MoreFieldLabel(label!),
        TextField(
          controller: controller,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          keyboardType: keyboardType,
          textDirection: textDirection,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: chzInputStyle,
          decoration: chzInput(hint: hint),
        ),
        if (note != null) ...[
          const SizedBox(height: 5),
          Text(
            note!,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 10.5,
              color: Color(0xFF8B7BAA),
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// زر اختيار صغير (شرائح) قابل للاستخدام في النماذج.
class MoreSelectChip extends StatelessWidget {
  const MoreSelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? ChzColors.purple;
    return Material(
      color: selected ? c : const Color(0x590D0A24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: selected ? c : ChzColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : ChzColors.violet,
            ),
          ),
        ),
      ),
    );
  }
}
