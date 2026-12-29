import 'package:learn_relay/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

class Panel extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final BorderRadius? radius;
  const Panel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius,
  });
  @override
  Widget build(BuildContext context) {
    final r = radius ?? BorderRadius.circular(22);
    return Material(
      color: color,
      borderRadius: r,
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: r,
            border: color == Colors.white ? Border.all(color: line) : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color, background;
  const Tag(
    this.text, {
    super.key,
    this.icon,
    this.color = green,
    this.background = mint,
  });
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

class Logo extends StatelessWidget {
  final bool light;
  const Logo({super.key, this.light = false});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: light ? mint : green,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.auto_stories_rounded,
              color: light ? green : Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 9),
          Text(
            'learnrelay',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: light ? Colors.white : ink,
              letterSpacing: -1.0,
            ),
          ),
        ],
      );
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String title, body;
  final Widget? action;
  const Empty(this.icon, this.title, this.body, {super.key, this.action});
  @override
  Widget build(BuildContext context) => Panel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            CircleAvatar(
              radius: 32,
              backgroundColor: mint,
              child: Icon(icon, color: green, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
            if (action != null) ...[const SizedBox(height: 15), action!],
            const SizedBox(height: 8),
          ],
        ),
      );
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color color, background;
  const ProgressLine(
    this.value, {
    super.key,
    this.color = green,
    this.background = mint,
  });
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1),
          minHeight: 7,
          color: color,
          backgroundColor: background,
        ),
      );
}

Future<void> report(
  BuildContext context,
  Future<void> Function() work, {
  String? success,
}) async {
  try {
    await work();
    if (context.mounted && success != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}
