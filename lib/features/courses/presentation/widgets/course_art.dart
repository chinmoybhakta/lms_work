
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:material_ui/material_ui.dart';

class CourseArt extends StatelessWidget {
  final J course;
  final double size;
  final bool live;
  const CourseArt(this.course, {super.key, this.size = 66, this.live = false});
  @override
  Widget build(BuildContext context) {
    final category = s(course, 'category').toLowerCase();
    final design = category.contains('design') || category.contains('ux');
    final coding = category.contains('program') || category.contains('backend');
    final color = design
        ? const Color(0xFFFBEBD5)
        : coding
            ? const Color(0xFFE4E6FA)
            : const Color(0xFFDCEFE6);
    final fg = design
        ? const Color(0xFF9E6C31)
        : coding
            ? const Color(0xFF635B99)
            : green;
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        design
            ? Icons.design_services_rounded
            : coding
                ? Icons.code_rounded
                : Icons.auto_stories_rounded,
        color: fg,
        size: size * .44,
      ),
    );
    if (!live || s(course, 'thumbnailUrl').isEmpty) return fallback;
    final url = s(course, 'thumbnailUrl');
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 2).round(),
        errorBuilder: (_, __, ___) => fallback,
        loadingBuilder: (c, w, p) => p == null ? w : fallback,
      ),
    );
  }
}
