import 'package:flutter/material.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/study_deadline.dart';
import '../study_deadline_labels.dart';

extension AssignmentColors on BuildContext {
  ColorScheme get scheme => Theme.of(this).colorScheme;
  bool get night => scheme.brightness == Brightness.dark;
  Color get coffee => night ? scheme.primary : const Color(0xff895636);
  Color get cream =>
      night ? scheme.surfaceContainerHigh : const Color(0xfff1e3cd);
  Color get page =>
      night ? Theme.of(this).scaffoldBackgroundColor : const Color(0xfff9f6ef);
  Color get track =>
      night ? scheme.surfaceContainerHighest : const Color(0xffede8df);
  Color get sage => night ? const Color(0xffc4dca9) : const Color(0xff61734d);
  Color get muted => night ? scheme.onSurfaceVariant : const Color(0xff76695e);
  Color get urgent => night ? scheme.error : const Color(0xffa24f3e);
  AppBar studyBar(String title, {List<Widget>? actions}) => AppBar(
    backgroundColor: page,
    centerTitle: true,
    surfaceTintColor: Colors.transparent,
    title: Text(
      title,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
    actions: actions,
  );
}

const heading = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
const strong = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
Widget sectionTitle(String title) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 10),
  child: Text(title, style: heading),
);

class StudyAction extends StatelessWidget {
  const StudyAction(
    this.label,
    this.onTap, {
    super.key,
    this.icon = Icons.check,
  });
  final String label;
  final VoidCallback? onTap;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: context.coffee,
        foregroundColor: context.night
            ? context.scheme.onPrimary
            : Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class DeadlineBadge extends StatelessWidget {
  const DeadlineBadge(this.item, this.now, {super.key, this.showSync = true});
  final StudyDeadline item;
  final DateTime now;
  final bool showSync;
  @override
  Widget build(BuildContext context) {
    final status = item.statusAt(now);
    final done = status == DeadlineStatus.submitted;
    final color = status == DeadlineStatus.overdue
        ? context.urgent
        : status == DeadlineStatus.todo
        ? context.muted
        : context.sage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: !context.night && color == context.sage
            ? const Color(0xffe8eedc)
            : color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        done && item.personal
            ? 'Đã hoàn thành'
            : done && showSync && item.submissionPath != null && !item.confirmed
            ? 'Chờ đồng bộ'
            : status.label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StudyFileRow extends StatelessWidget {
  const StudyFileRow(
    this.title, {
    super.key,
    this.source,
    this.meta,
    this.onTap,
    this.trailing,
  });
  final String title;
  final String? source, meta;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(source ?? '');
    final link = uri != null && ['http', 'https'].contains(uri.scheme);
    final path = uri?.path ?? '';
    final ext = RegExp(
      r'\.([a-zA-Z0-9]{1,5})$',
    ).firstMatch(path.isEmpty ? title : path)?.group(1)?.toUpperCase();
    final image = ['PNG', 'JPG', 'JPEG', 'WEBP', 'GIF'].contains(ext);
    final color = ext == 'PDF'
        ? context.urgent
        : link || image
        ? context.sage
        : context.coffee;
    final info = meta ?? (link ? uri.host : ext ?? 'Tài liệu');
    return PaperCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: image
                  ? Icon(Icons.image_outlined, color: color)
                  : ext != null
                  ? FittedBox(
                      child: Text(
                        ext,
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : Icon(
                      link ? Icons.link : Icons.description_outlined,
                      color: color,
                      size: 19,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: strong),
                Text(
                  info,
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
  }
}
