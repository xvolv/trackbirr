import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class SpendingOverviewChart extends StatelessWidget {
  const SpendingOverviewChart({super.key});

  @override
  Widget build(BuildContext context) {
    final values = <double>[420, 620, 310, 820, 560, 710, 460];
    final labels = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return CustomPaint(
      painter: _SpendingChartPainter(values: values),
      child: Padding(
        padding: const EdgeInsets.only(left: 28, right: 8, top: 8, bottom: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final label in labels)
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SpendingChartPainter extends CustomPainter {
  final List<double> values;

  _SpendingChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final chartRect = Rect.fromLTWH(28, 8, size.width - 36, size.height - 32);

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const gridLines = 4;
    for (var i = 0; i <= gridLines; i++) {
      final y = chartRect.top + (chartRect.height / gridLines) * i;
      canvas.drawLine(Offset(chartRect.left, y), Offset(chartRect.right, y), gridPaint);
    }

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final dx = chartRect.left + (chartRect.width / (values.length - 1)) * i;
      final t = (values[i] - minV) / range;
      final dy = chartRect.bottom - (chartRect.height * t);
      points.add(Offset(dx, dy));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, chartRect.bottom)
      ..lineTo(points.first.dx, chartRect.bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x336C63FF), Color(0x006C63FF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(chartRect)
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = AppColors.primary;
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpendingChartPainter oldDelegate) {
    if (oldDelegate.values.length != values.length) return true;
    for (var i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) return true;
    }
    return false;
  }
}
