import 'package:flutter/material.dart';

const coffee = Color(0xffa77751);
const sage = Color(0xff7e9069);
const clay = Color(0xffba8069);

extension SchedulePalette on BuildContext {
  bool get night => Theme.of(this).brightness == Brightness.dark;
  Color get paper =>
      night ? Theme.of(this).colorScheme.surface : const Color(0xfff8f5ee);
  Color get tile => night
      ? Theme.of(this).colorScheme.surfaceContainerHigh
      : const Color(0xfffffdf9);
  Color get ink => night ? Colors.white : const Color(0xff302a25);
  Color get muted => night ? Colors.white70 : const Color(0xff83776b);
  Color get line => night ? Colors.white24 : const Color(0xffebdece);
  Color get accent => night ? const Color(0xffdfb38e) : coffee;
  Color get sand => night ? const Color(0xff644933) : const Color(0xffefe1cb);
}

TextStyle bold(double size, [Color? color]) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
  letterSpacing: 0,
);

class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.radius = 17,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  @override
  Widget build(BuildContext context) => Material(
    color: context.tile,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class ScheduleRow extends StatelessWidget {
  const ScheduleRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => PaperCard(
    radius: 14,
    onTap: onTap,
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: context.night ? context.sand : const Color(0xfff3ece1),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: context.accent, size: 19),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: bold(13.5, context.ink)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: context.muted),
              ),
            ],
          ),
        ),
        if (onTap != null)
          Icon(Icons.chevron_right, size: 17, color: context.accent),
      ],
    ),
  );
}

class SchedulePage extends StatelessWidget {
  const SchedulePage({
    super.key,
    required this.title,
    required this.content,
    this.footer,
    this.back,
  });
  final String title;
  final Widget content;
  final Widget? footer;
  final VoidCallback? back;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.paper,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: context.ink, letterSpacing: 0),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 49),
                child: Row(
                  children: [
                    BackButton(color: context.accent, onPressed: back),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: bold(17.5, context.ink),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Divider(height: 1, color: context.line),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: content,
                ),
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 7),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ScheduleButton extends StatelessWidget {
  const ScheduleButton(
    this.text,
    this.action, {
    super.key,
    this.secondary = false,
  });
  final String text;
  final VoidCallback? action;
  final bool secondary;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: action,
    style: FilledButton.styleFrom(
      foregroundColor: secondary ? context.ink : Colors.white,
      backgroundColor: secondary ? context.tile : const Color(0xff986d4b),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: secondary ? BorderSide(color: context.line) : BorderSide.none,
      ),
      minimumSize: const Size.fromHeight(45),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      ),
    ),
  );
}

Future<bool?> scheduleDialog(
  BuildContext context, {
  required String title,
  required String message,
  bool deleting = false,
  String confirm = 'Hoàn tất',
}) => showDialog<bool>(
  context: context,
  useSafeArea: false,
  barrierDismissible: deleting,
  barrierColor: const Color(0x55362c23),
  builder: (context) => Dialog(
    backgroundColor: context.tile,
    insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: deleting
                ? const Color(0xfff3e3d5)
                : const Color(0xffe6eddd),
            child: deleting
                ? Text('!', style: bold(25, coffee))
                : const Icon(Icons.check, color: sage, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: bold(17.5, context.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 11),
          Text(
            message,
            style: TextStyle(fontSize: 11, height: 1.7, color: context.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 49),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: ScheduleButton(
                  confirm,
                  () => Navigator.pop(context, true),
                ),
              ),
              if (deleting)
                Expanded(
                  child: ScheduleButton(
                    'Hủy',
                    () => Navigator.pop(context, false),
                    secondary: true,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  ),
);
