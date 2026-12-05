import 'package:material_ui/material_ui.dart';

/// Formats dollar amounts cleanly (`$80` for whole numbers, `$40.50` otherwise).
String formatUsd(num value) {
  final safe = value.isFinite ? value.toDouble() : 0.0;
  if (safe == safe.roundToDouble()) {
    return '\$${safe.toInt()}';
  }
  return '\$${safe.toStringAsFixed(2)}';
}

/// Lightweight animated progress bar using a GPU-friendly fractionally sized bar.
class AnimatedMoneyBar extends StatelessWidget {
  const AnimatedMoneyBar({
    super.key,
    required this.value,
    required this.max,
    required this.color,
    this.height = 7,
  });

  final double value;
  final double max;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final targetRatio = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    final trackColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetRatio),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (context, ratio, _) {
            return FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
