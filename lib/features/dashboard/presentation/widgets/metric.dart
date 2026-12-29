

import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:material_ui/material_ui.dart';

class Metric extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const Metric(this.icon, this.value, this.label, {super.key});
  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: green, size: 22),
            const SizedBox(height: 9),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                letterSpacing: -.8,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
            ),
          ],
        ),
      );
}
