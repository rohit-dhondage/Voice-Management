import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Single point in [AppLineChart].
class AppChartPoint {
  const AppChartPoint({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

/// Lightweight smooth line chart with dot markers and a subtle grid using
/// `CustomPainter` (zero external chart package).
///
/// Always requires a human-readable [summaryText] for screen readers.
class AppLineChart extends StatelessWidget {
  const AppLineChart({
    super.key,
    required this.points,
    required this.summaryText,
    this.accentColor,
    this.height = 160,
    this.showSummaryCaption = true,
  });

  final List<AppChartPoint> points;
  final String summaryText;
  final Color? accentColor;
  final double height;
  final bool showSummaryCaption;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final lineColor = accentColor ?? context.accentColors.blue.foreground;

    return Semantics(
      label: summaryText,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (points.isEmpty)
            SizedBox(
              height: height * 0.6,
              child: Center(
                child: Text(
                  'No trend data yet',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineChartPainter(
                  points: points,
                  lineColor: lineColor,
                  gridColor: colorScheme.outlineVariant,
                  surfaceColor: colorScheme.surface,
                ),
              ),
            ),
          if (points.length >= 2) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    points.first.label,
                    style: context.textTheme.labelSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    points.last.label,
                    style: context.textTheme.labelSmall,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ],
          if (showSummaryCaption) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              summaryText,
              style: context.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.surfaceColor,
  });

  final List<AppChartPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padH = 10.0;
    const padV = 12.0;
    final drawW = (size.width - padH * 2).clamp(1.0, double.infinity);
    final drawH = (size.height - padV * 2).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = padV + (drawH * i / 2);
      canvas.drawLine(
        Offset(padH, y),
        Offset(size.width - padH, y),
        gridPaint,
      );
    }

    final minV = points.map((p) => p.value).reduce((a, b) => a < b ? a : b);
    final maxV = points.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);

    Offset pointOffset(int index) {
      final x = points.length == 1
          ? size.width / 2
          : padH + (drawW * index / (points.length - 1));
      final normalized =
          (maxV - minV).abs() < 0.001 ? 0.5 : (points[index].value - minV) / span;
      final y = padV + drawH * (1 - normalized);
      return Offset(x, y);
    }

    final offsets = List<Offset>.generate(points.length, pointOffset);

    if (offsets.length >= 2) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 0; i < offsets.length - 1; i++) {
        final curr = offsets[i];
        final next = offsets[i + 1];
        final midX = (curr.dx + next.dx) / 2;
        path.cubicTo(midX, curr.dy, midX, next.dy, next.dx, next.dy);
      }

      final linePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, linePaint);
    }

    final dotFill = Paint()..color = lineColor;
    final dotStroke = Paint()
      ..color = surfaceColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (final offset in offsets) {
      canvas.drawCircle(offset, 4.5, dotFill);
      canvas.drawCircle(offset, 4.5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}
