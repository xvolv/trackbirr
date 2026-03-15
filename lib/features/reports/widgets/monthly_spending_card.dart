import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class MonthlySpendingCard extends StatelessWidget {
  final List<double> weeklyTotals;

  const MonthlySpendingCard({super.key, required this.weeklyTotals});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: _MonthlyBars(weeklyTotals: weeklyTotals),
      ),
    );
  }
}

class _MonthlyBars extends StatelessWidget {
  final List<double> weeklyTotals;

  const _MonthlyBars({required this.weeklyTotals});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BarsPainter(weeklyTotals: weeklyTotals),
    );
  }
}

class _BarsPainter extends CustomPainter {
  final List<double> weeklyTotals;

  _BarsPainter({required this.weeklyTotals});

  @override
  void paint(Canvas canvas, Size size) {
    final chartRect = Rect.fromLTWH(36, 12, size.width - 48, size.height - 44);

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = chartRect.top + (chartRect.height / 4) * i;
      canvas.drawLine(Offset(chartRect.left, y), Offset(chartRect.right, y), gridPaint);
    }

    final maxVal = weeklyTotals.reduce(math.max);
    final bars = maxVal > 0
        ? weeklyTotals.map((v) => (v / maxVal).clamp(0.0, 1.0)).toList()
        : <double>[0.0, 0.0, 0.0, 0.0];
    final labels = <String>['W1', 'W2', 'W3', 'W4'];

    final barW = chartRect.width / (bars.length * 2.2);
    final spacing = (chartRect.width - (barW * bars.length)) / (bars.length + 1);

    final gradient = const LinearGradient(
      colors: [AppColors.primary, AppColors.primary2],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    final labelStyle = const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textTertiary,
    );

    for (var i = 0; i < bars.length; i++) {
      final left = chartRect.left + spacing * (i + 1) + barW * i;
      final h = chartRect.height * bars[i];
      final top = chartRect.bottom - h;

      if (h > 0) {
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barW, h),
          const Radius.circular(10),
        );

        final paint = Paint()
          ..shader = gradient.createShader(Rect.fromLTWH(left, top, barW, h))
          ..style = PaintingStyle.fill;

        canvas.drawRRect(rrect, paint);
      }

      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(
        canvas,
        Offset(left + (barW - tp.width) / 2, chartRect.bottom + 8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) {
    for (var i = 0; i < weeklyTotals.length; i++) {
      if (i >= oldDelegate.weeklyTotals.length || oldDelegate.weeklyTotals[i] != weeklyTotals[i]) {
        return true;
      }
    }
    return false;
  }
}
