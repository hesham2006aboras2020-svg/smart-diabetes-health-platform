import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../data/glucose_models.dart';
import '../../home/presentation/patient_dashboard_controller.dart';
import 'glucose_trend_chart.dart';

final analyticsReadingsProvider = FutureProvider.autoDispose
    .family<List<GlucoseReading>, int>(
      (ref, days) =>
          ref.watch(glucoseRepositoryProvider).getRecentReadings(days: days),
    );

final analyticsSummaryProvider = FutureProvider.autoDispose
    .family<GlucoseSummary, int>(
      (ref, days) =>
          ref.watch(glucoseRepositoryProvider).getSummary(days: days),
    );

class GlucoseAnalyticsPage extends ConsumerStatefulWidget {
  const GlucoseAnalyticsPage({super.key});

  @override
  ConsumerState<GlucoseAnalyticsPage> createState() =>
      _GlucoseAnalyticsPageState();
}

class _GlucoseAnalyticsPageState extends ConsumerState<GlucoseAnalyticsPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final readings = ref.watch(analyticsReadingsProvider(_days));
    final summary = ref.watch(analyticsSummaryProvider(_days));

    return Scaffold(
      appBar: AppBar(title: const Text('تحليل قراءات السكر')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 أيام')),
                ButtonSegment(value: 14, label: Text('14 يومًا')),
                ButtonSegment(value: 30, label: Text('30 يومًا')),
              ],
              selected: {_days},
              onSelectionChanged: (selected) {
                setState(() => _days = selected.first);
              },
            ),
          ),
          Expanded(
            child: readings.when(
              loading: () =>
                  const AppLoadingState(label: 'جارٍ تحميل التحليلات...'),
              error: (_, _) => AppErrorState(
                message: 'تعذر تحميل قراءات السكر.',
                onRetry: () => ref.invalidate(analyticsReadingsProvider(_days)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.show_chart_rounded,
                    title: 'لا توجد بيانات كافية للتحليل',
                    message: 'سجّل قراءات خلال الفترة المحددة لعرض التحليل.',
                  );
                }

                return summary.when(
                  loading: () =>
                      const AppLoadingState(label: 'جارٍ تجهيز ملخص الفترة...'),
                  error: (_, _) => AppErrorState(
                    message: 'تعذر تحميل ملخص قراءات السكر.',
                    onRetry: () =>
                        ref.invalidate(analyticsSummaryProvider(_days)),
                  ),
                  data: (value) => LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      return ListView(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 32 : 18,
                          14,
                          wide ? 32 : 18,
                          28,
                        ),
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1120),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SectionHeader(
                                    title: 'ملخص آخر $_days أيام',
                                    subtitle:
                                        'بيانات الفترة المحددة من سجلك الصحي',
                                  ),
                                  const SizedBox(height: 12),
                                  _SummaryGrid(summary: value),
                                  const SizedBox(height: 22),
                                  const SectionHeader(
                                    title: 'اتجاه السكر',
                                    subtitle: 'القيم معروضة بوحدة mg/dL',
                                  ),
                                  const SizedBox(height: 10),
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: GlucoseTrendChart(
                                        readings: items,
                                        height: 230,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        'الرسم يوضح اتجاه القراءات المسجلة. '
                                        'هذا العرض للمساعدة على المتابعة وليس تشخيصًا طبيًا.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                              height: 1.5,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final GlucoseSummary summary;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _AnalyticsMetric(
        'المتوسط',
        _value(summary.average),
        'mg/dL',
        Icons.show_chart_rounded,
      ),
      _AnalyticsMetric(
        'ضمن النطاق',
        _percentage(summary.inRangePercentage),
        '%',
        Icons.check_circle_outline_rounded,
      ),
      _AnalyticsMetric(
        'مرتفع',
        _percentage(summary.highPercentage),
        '%',
        Icons.arrow_upward_rounded,
      ),
      _AnalyticsMetric(
        'منخفض',
        _percentage(summary.lowPercentage),
        '%',
        Icons.arrow_downward_rounded,
      ),
      _AnalyticsMetric(
        'عدد القراءات',
        summary.numberOfReadings.toString(),
        null,
        Icons.water_drop_outlined,
      ),
      _AnalyticsMetric(
        'الاتجاه',
        _trendLabel(summary.trend),
        null,
        Icons.trending_up_rounded,
      ),
      _AnalyticsMetric(
        'أعلى قراءة',
        _value(summary.maximum),
        'mg/dL',
        Icons.keyboard_double_arrow_up_rounded,
      ),
      _AnalyticsMetric(
        'أقل قراءة',
        _value(summary.minimum),
        'mg/dL',
        Icons.keyboard_double_arrow_down_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 560
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: constraints.maxWidth < 560 ? 1.05 : 1.4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return AppMetricCard(
              title: metric.title,
              value: metric.value,
              suffix: metric.suffix,
              icon: metric.icon,
            );
          },
        );
      },
    );
  }

  static String _value(double? value) =>
      value == null ? '—' : value.toStringAsFixed(0);

  static String _percentage(double? value) =>
      value == null ? '—' : value.toStringAsFixed(1);
}

class _AnalyticsMetric {
  const _AnalyticsMetric(this.title, this.value, this.suffix, this.icon);

  final String title;
  final String value;
  final String? suffix;
  final IconData icon;
}

String _trendLabel(String value) => switch (value) {
  'Improving' => 'تحسن',
  'Worsening' => 'تراجع',
  'Stable' => 'مستقر',
  _ => 'غير كافٍ',
};
