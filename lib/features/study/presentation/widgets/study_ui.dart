import 'package:flutter/material.dart';
import 'academic_ui.dart';
export 'academic_ui.dart';

extension StudyPalette on BuildContext {
  Color get olive => night ? sage : const Color(0xff536f49);
  Color get leaf =>
      night ? olive.withValues(alpha: .16) : const Color(0xffe6eddc);
  Color get paper => night ? scheme.surfaceContainer : const Color(0xfffffdf9);
  Color get sand => night ? cream : const Color(0xfff2e3cc);
  Color get line => night ? track : const Color(0xffe8e1d6);
  Color get onCoffee => night ? scheme.onPrimary : Colors.white;
  ButtonStyle get mainStyle => FilledButton.styleFrom(
    backgroundColor: coffee,
    foregroundColor: onCoffee,
    minimumSize: const Size(0, 52),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  );
}

class StudyBox extends StatelessWidget {
  const StudyBox(
    this.child, {
    super.key,
    this.fill,
    this.onTap,
    this.padding = 16,
    this.border,
    this.height = 0,
  });
  final Widget child;
  final Color? fill, border;
  final double padding, height;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: fill ?? context.paper,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: border ?? (fill == null ? context.line : Colors.transparent),
      ),
    ),
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.all(padding),
        child: child,
      ),
    ),
  );
}

Widget studyLine(BuildContext c, double value, {bool coffee = false}) =>
    LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: 7,
      borderRadius: BorderRadius.circular(8),
      backgroundColor: c.line,
      color: coffee ? c.coffee : c.olive,
    );
Widget spreadStudy(Widget first, Widget last) => Wrap(
  alignment: WrapAlignment.spaceBetween,
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: 6,
  runSpacing: 4,
  children: [first, last],
);
Widget studyFooter(BuildContext c, String label, VoidCallback? tap) => SafeArea(
  top: false,
  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 14),
  child: FilledButton(
    style: c.mainStyle.copyWith(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(54)),
    ),
    onPressed: tap,
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  ),
);
String focusTime(Duration d) {
  if (d.inHours > 0) {
    return '${d.inHours} giờ${d.inMinutes % 60 == 0 ? '' : ' ${d.inMinutes % 60} phút'}';
  }
  return d.inMinutes == 0 && d.inSeconds > 0
      ? '${d.inSeconds} giây'
      : '${d.inMinutes} phút';
}
