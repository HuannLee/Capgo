import '../../../../core/widgets/paper_card.dart';
import 'package:flutter/material.dart';
import 'assignment_ui.dart';
export 'assignment_ui.dart';
export '../../../../core/widgets/paper_card.dart';

class AcademicPanel extends StatelessWidget {
  const AcademicPanel({super.key, required this.children, this.sage = false});
  final List<Widget> children;
  final bool sage;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: sage
          ? (context.night
                ? context.sage.withValues(alpha: .13)
                : const Color(0xffe8eedc))
          : context.cream,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

class AcademicTabs extends StatelessWidget {
  const AcademicTabs(
    this.labels,
    this.index,
    this.onChange, {
    super.key,
    this.enabledThrough,
  });
  final List<String> labels;
  final int index;
  final int? enabledThrough;
  final ValueChanged<int> onChange;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.track,
      borderRadius: BorderRadius.circular(14),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                selected: i == index,
                child: Material(
                  color: i == index
                      ? context.scheme.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: i > (enabledThrough ?? labels.length)
                        ? null
                        : () => onChange(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 3,
                      ),
                      child: Center(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: labels.length > 2 ? 12 : 13,
                            fontWeight: FontWeight.w700,
                            color: i == index ? context.coffee : context.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

InputDecoration academicField(BuildContext context, String label) =>
    InputDecoration(
      labelText: label,
      filled: true,
      fillColor: context.scheme.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 17),
      errorMaxLines: 3,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: context.track),
      ),
    );
Widget academicMetric(
  BuildContext context,
  String label,
  String value, {
  bool reverse = false,
}) {
  final title = Text(
    label,
    style: TextStyle(fontSize: reverse ? 11 : 13, color: context.muted),
  );
  final number = Text(
    value,
    style: heading.copyWith(fontSize: reverse ? 21 : 24),
  );
  return Expanded(
    child: PaperCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: reverse ? [number, title] : [title, number],
      ),
    ),
  );
}
