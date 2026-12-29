

import 'package:learn_relay/core/utils/json.dart';
import 'package:material_ui/material_ui.dart';

IconData lessonIcon(J l) => switch (s(l, 'type')) {
      'video' => Icons.play_circle_outline_rounded,
      'audio' => Icons.headphones_rounded,
      'pdf' => Icons.picture_as_pdf_outlined,
      _ => Icons.article_outlined,
    };
String lessonLabel(J l) => switch (s(l, 'type')) {
      'video' => 'Video',
      'audio' => 'Audio',
      'pdf' => 'PDF',
      _ => 'Article',
    };
String timeLabel(int secs) =>
    '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
