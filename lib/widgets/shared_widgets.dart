// lib/widgets/shared_widgets.dart
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

String fmtRp(double amount) {
  final n = amount.toInt();
  final s = n.toString();
  final buf = StringBuffer('Rp ');
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

class StatCard extends StatelessWidget {
  final String label, value;
  final String? subtitle;
  final IconData icon;
  final Color color, bgColor;
  final Color? subtitleColor;
  final bool alert;
  const StatCard({super.key, required this.label, required this.value, this.subtitle, required this.icon, required this.color, required this.bgColor, this.subtitleColor, this.alert = false});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSub))),
      ]),
      const SizedBox(height: 10),
      Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
      if (subtitle != null) ...[
        const SizedBox(height: 3),
        Text(subtitle!, style: TextStyle(fontSize: 12,
          color: subtitleColor ?? (alert ? AppColors.red : AppColors.textFaint),
          fontWeight: (alert || subtitleColor != null) ? FontWeight.w700 : FontWeight.w400)),
      ],
    ]),
  );
}

class AppBadge extends StatelessWidget {
  final String label;
  final Color color, bgColor;
  const AppBadge({super.key, required this.label, required this.color, required this.bgColor});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
  );
}

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? color, textColor;
  final bool outlined;
  final double? width;
  final EdgeInsets? padding;
  final Widget? icon;
  const AppButton({super.key, required this.label, this.onTap, this.color, this.textColor, this.outlined = false, this.width, this.padding, this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: outlined ? Colors.transparent : (color ?? AppColors.accent),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: outlined ? BoxDecoration(border: Border.all(color: color ?? AppColors.accent), borderRadius: BorderRadius.circular(10)) : null,
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[icon!, const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: outlined ? (color ?? AppColors.accent) : (textColor ?? Colors.white))),
          ]),
        ),
      ),
    ),
  );
}

class AppInput extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  const AppInput({super.key, required this.label, this.hint, this.controller, this.keyboardType, this.obscureText = false, this.onChanged, this.maxLines = 1});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textFaint, letterSpacing: 0.6)),
    const SizedBox(height: 5),
    TextField(controller: controller, keyboardType: keyboardType, obscureText: obscureText, onChanged: onChanged, maxLines: maxLines,
      style: const TextStyle(fontSize: 13, color: AppColors.text),
      decoration: InputDecoration(hintText: hint)),
  ]);
}

class AppModal extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final double width;
  const AppModal({super.key, required this.title, required this.child, this.actions, this.width = 480});
  @override
  Widget build(BuildContext context) => Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: Container(
      constraints: BoxConstraints(maxWidth: width, maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
          child: Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text))),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, size: 20, color: AppColors.textFaint)),
          ]),
        ),
        const Divider(height: 1),
        Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)),
        if (actions != null) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(mainAxisAlignment: MainAxisAlignment.end,
              children: actions!.map((a) => Padding(padding: const EdgeInsets.only(left: 8), child: a)).toList()),
          ),
        ],
      ]),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle({super.key, required this.title, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
    if (action != null) GestureDetector(onTap: onAction,
      child: Text(action!, style: const TextStyle(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.w600))),
  ]);
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Icon(icon, size: 64, color: AppColors.textFaint),
    const SizedBox(height: 16),
    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSub)),
    const SizedBox(height: 6),
    Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textFaint)),
  ]));
}
