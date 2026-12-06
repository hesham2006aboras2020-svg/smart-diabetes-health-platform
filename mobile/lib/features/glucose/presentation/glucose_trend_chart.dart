import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../data/glucose_models.dart';
import '../data/glucose_unit_converter.dart';

class GlucoseTrendChart extends StatelessWidget {
  const GlucoseTrendChart({
    super.key,
    required this.readings,
    this.height = 190,
  });

  final List<GlucoseReading> readings;
  final double height;

  @override
  Widget build(BuildContext context) {
    final chronological = readings.toList()
      ..sort((a, b) => a.measurementDateTime.compareTo(b.measurementDateTime));
    final points = chronological.length > 30
        ? chronological.sublist(chronological.length - 30)
        : chronological;
    if (points.length < 2) {
      return const SizedBox.shrink();
    }

    final latest = points.last;
    final semantics =
        'مخطط خطي لقراءات السكر، ${points.length} قراءة. '
        'آخر قراءة ${GlucoseUnitConverter.toMgDl(latest.glucoseValue, latest.unit).toStringAsFixed(0)} '
        'mg/dL، ${_statusLabel(latest.status)}.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: semantics,
          child: ExcludeSemantics(
            child: SizedBox(
              height: height,
              child: CustomPaint(
                painter: _GlucoseTrendPainter(
                  points: points,
                  scheme: Theme.of(context).colorScheme,
                  brightness: Theme.of(context).brightness,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              _date(points.first.measurementDateTime),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              '70–180 mg/dL',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              _date(points.last.measurementDateTime),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _Legend(
              color: AppHealthColors.normal(context),
              label: 'ضمن النطاق',
            ),
            _Legend(color: AppHealthColors.high(context), label: 'مرتفع'),
            _Legend(color: AppHealthColors.low(context), label: 'منخفض'),
          ],
        ),
      ],
    );
  }

  static String _statusLabel(String status) => switch (status) {
    'Low' => 'منخفض',
    'High' => 'مرتفع',
    _ => 'ضمن النطاق',
  };

  static String _date(DateTime value) =>
      '${value.day}/${value.month} ${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _GlucoseTrendPainter extends CustomPainter {
  const _GlucoseTrendPainter({
    required this.points,
    required this.scheme,
    required this.brightness,
  });

  final List<GlucoseReading> points;
  final ColorScheme scheme;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.isEmpty) return;

    final values = points
        .map(
          (reading) =>
              GlucoseUnitConverter.toMgDl(reading.glucoseValue, reading.unit),
        )
        .toList();
    final minimum = values.reduce((a, b) => a < b ? a : b);
    final maximum = values.reduce((a, b) => a > b ? a : b);
    final minValue = math.min(50.0, minimum - 10);
    final maxValue = math.max(200.0, maximum + 10);
    final chart = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final gridPaint = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: 0.4)
      ..strokeWidth = 1;

    double yFor(double value) =>
        chart.bottom -
        ((value - minValue) / (maxValue - minValue)) * chart.height;

    final lower = yFor(70);
    final upper = yFor(180);
    final rangePaint = Paint()
      ..color = scheme.primary.withValues(
        alpha: brightness == Brightness.dark ? 0.08 : 0.06,
      );
    canvas.drawRect(
      Rect.fromLTRB(chart.left, upper, chart.right, lower),
      rangePaint,
    );
    for (final threshold in [70.0, 125.0, 180.0]) {
      final y = yFor(threshold);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }

    final locations = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = chart.left + chart.width * index / (values.length - 1);
      locations.add(Offset(x, yFor(values[index])));
    }

    final path = Path()..moveTo(locations.first.dx, locations.first.dy);
    for (var index = 1; index < locations.length; index++) {
      final previous = locations[index - 1];
      final current = locations[index];
      final middle = Offset(
        (previous.dx + current.dx) / 2,
        (previous.dy + current.dy) / 2,
      );
      path.quadraticBezierTo(previous.dx, previous.dy, middle.dx, middle.dy);
    }
    path.lineTo(locations.last.dx, locations.last.dy);

    final linePaint = Paint()
      ..color = scheme.primary
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, linePaint);

    for (var index = 0; index < locations.length; index++) {
      final status = points[index].status;
      final color = status == 'Low'
          ? AppHealthColors.lowFor(brightness)
          : status == 'High'
          ? AppHealthColors.highFor(brightness)
          : scheme.primary;
      canvas.drawCircle(locations[index], 4.5, Paint()..color = color);
      canvas.drawCircle(
        locations[index],
        7,
        Paint()
          ..color = scheme.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlucoseTrendPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.scheme != scheme ||
      oldDelegate.brightness != brightness;
}
