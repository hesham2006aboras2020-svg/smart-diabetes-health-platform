import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_states.dart';
import '../../alerts/presentation/alerts_page.dart';
import '../../glucose/data/glucose_models.dart';
import '../../glucose/data/glucose_unit_converter.dart';
import '../../glucose/presentation/add_glucose_page.dart';
import '../../glucose/presentation/glucose_analytics_page.dart';
import '../../glucose/presentation/glucose_history_page.dart';
import '../../glucose/presentation/glucose_trend_chart.dart';
import '../../health_reports/presentation/health_reports_page.dart';
import '../../medications/presentation/medications_page.dart';
import '../../profile/presentation/profile_page.dart';
import 'patient_dashboard_controller.dart';

class PatientDashboardPage extends ConsumerWidget {
  const PatientDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(patientDashboardProvider);
    final profile = ref.watch(profileProvider).asData?.value;
    if (state.loading) {
      return const AppLoadingState(label: 'جارٍ تجهيز ملخص صحتك...');
    }
    if (state.message != null) {
      return AppErrorState(
        message: state.message!,
        onRetry: () => ref.read(patientDashboardProvider.notifier).load(),
      );
    }

    final summary = state.summary!;
    final latest = state.readings.isEmpty ? null : state.readings.first;
    return RefreshIndicator(
      onRefresh: () => ref.read(patientDashboardProvider.notifier).load(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              wide ? 32 : 18,
              18,
              wide ? 32 : 18,
              112,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _WelcomeHeader(name: profile?.fullName),
                      const SizedBox(height: 18),
                      _HeroGlucoseCard(latest: latest, trend: summary.trend),
                      const SizedBox(height: 24),
                      const SectionHeader(
                        title: 'اختصارات',
                        subtitle: 'كل ما تحتاجه لمتابعة صحتك',
                      ),
                      const SizedBox(height: 12),
                      const _QuickActions(),
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'ملخص السكر',
                        subtitle:
                            'آخر 7 أيام • ${summary.numberOfReadings} قراءة',
                      ),
                      const SizedBox(height: 12),
                      _MetricsGrid(summary: summary),
                      const SizedBox(height: 22),
                      SectionHeader(
                        title: 'اتجاه القراءات',
                        subtitle: 'آخر 7 أيام',
                      ),
                      const SizedBox(height: 10),
                      if (state.readings.length >= 2)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: GlucoseTrendChart(
                              readings: state.readings,
                              height: 190,
                            ),
                          ),
                        )
                      else
                        const AppEmptyState(
                          icon: Icons.show_chart_rounded,
                          title: 'الرسم البياني سيظهر قريبًا',
                          message:
                              'أضف قراءتين أو أكثر لعرض اتجاه السكر بصريًا.',
                        ),
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'آخر القراءات',
                        subtitle: 'أحدث 5 قراءات مسجلة',
                        action: TextButton(
                          onPressed: () =>
                              _open(context, const GlucoseHistoryPage()),
                          child: const Text('عرض الكل'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (state.readings.isEmpty)
                        const AppEmptyState(
                          icon: Icons.water_drop_outlined,
                          title: 'لا توجد قراءات بعد',
                          message: 'سجّل أول قراءة لتبدأ متابعة المؤشرات.',
                        )
                      else
                        ...state.readings
                            .take(5)
                            .map(
                              (reading) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _ReadingTile(reading: reading),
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
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مساء الخير',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                name?.trim().isNotEmpty == true ? name! : 'أهلًا بك',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        AppIconContainer(
          icon: Icons.person_outline_rounded,
          size: 52,
          iconSize: 26,
          color: theme.colorScheme.primary,
        ),
      ],
    );
  }
}

class _HeroGlucoseCard extends StatelessWidget {
  const _HeroGlucoseCard({required this.latest, required this.trend});

  final GlucoseReading? latest;
  final String trend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reading = latest;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              theme.colorScheme.primaryContainer,
              theme.colorScheme.surfaceContainerHighest,
            ],
          ),
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'آخر قراءة للسكر',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (reading != null) _GlucoseStatusChip(status: reading.status),
              ],
            ),
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      reading?.glucoseValue.toStringAsFixed(0) ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (reading != null) ...[
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        GlucoseUnitConverter.label(reading.unit),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (reading != null)
                  _HeroDetail(
                    icon: Icons.schedule_rounded,
                    label: _dateLabel(reading.measurementDateTime),
                  ),
                if (reading != null)
                  _HeroDetail(
                    icon: Icons.restaurant_outlined,
                    label: _contextLabel(reading.measurementContext),
                  ),
                _HeroDetail(
                  icon: Icons.trending_up_rounded,
                  label: 'الاتجاه: ${_trendLabel(trend)}',
                ),
              ],
            ),
            if (reading == null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    PatientDashboardPage._open(context, const AddGlucosePage()),
                icon: const Icon(Icons.add_rounded),
                label: const Text('إضافة قراءة'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroDetail extends StatelessWidget {
  const _HeroDetail({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.add_chart_rounded,
        label: 'إضافة قراءة',
        onTap: () => _open(context, const AddGlucosePage()),
      ),
      _QuickAction(
        icon: Icons.history_rounded,
        label: 'سجل القراءات',
        onTap: () => _open(context, const GlucoseHistoryPage()),
      ),
      _QuickAction(
        icon: Icons.medication_outlined,
        label: 'الأدوية',
        onTap: () => _open(context, const MedicationsPage()),
      ),
      _QuickAction(
        icon: Icons.assessment_outlined,
        label: 'التقارير',
        onTap: () => _open(context, const HealthReportsPage()),
      ),
      _QuickAction(
        icon: Icons.warning_amber_rounded,
        label: 'التنبيهات',
        onTap: () => _open(context, const AlertsPage()),
      ),
      _QuickAction(
        icon: Icons.show_chart_rounded,
        label: 'تحليل السكر',
        onTap: () => _open(context, const GlucoseAnalyticsPage()),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 82,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];
            return Card(
              child: InkWell(
                onTap: action.onTap,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      AppIconContainer(
                        icon: action.icon,
                        size: 44,
                        iconSize: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          action.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _QuickAction {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.summary});

  final GlucoseSummary summary;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _Metric(
        'المتوسط',
        _value(summary.average),
        'mg/dL',
        Icons.show_chart,
        AppHealthColors.normal(context),
      ),
      _Metric(
        'ضمن النطاق',
        _percentage(summary.inRangePercentage),
        '%',
        Icons.check_circle_outline,
        AppHealthColors.normal(context),
      ),
      _Metric(
        'مرتفع',
        _percentage(summary.highPercentage),
        '%',
        Icons.arrow_upward_rounded,
        AppHealthColors.high(context),
      ),
      _Metric(
        'منخفض',
        _percentage(summary.lowPercentage),
        '%',
        Icons.arrow_downward_rounded,
        AppHealthColors.low(context),
      ),
      _Metric(
        'عدد القراءات',
        summary.numberOfReadings.toString(),
        null,
        Icons.water_drop_outlined,
        null,
      ),
      _Metric(
        'أعلى قراءة',
        _value(summary.maximum),
        'mg/dL',
        Icons.keyboard_double_arrow_up_rounded,
        AppHealthColors.high(context),
      ),
      _Metric(
        'أقل قراءة',
        _value(summary.minimum),
        'mg/dL',
        Icons.keyboard_double_arrow_down_rounded,
        AppHealthColors.low(context),
      ),
      _Metric(
        'الاتجاه',
        _trendLabel(summary.trend),
        null,
        Icons.trending_up_rounded,
        null,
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
              color: metric.color,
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

class _Metric {
  const _Metric(this.title, this.value, this.suffix, this.icon, this.color);

  final String title;
  final String value;
  final String? suffix;
  final IconData icon;
  final Color? color;
}

class _ReadingTile extends StatelessWidget {
  const _ReadingTile({required this.reading});

  final GlucoseReading reading;

  @override
  Widget build(BuildContext context) {
    final status = _statusDetails(reading.status);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: AppIconContainer(
          icon: status.$2,
          color: _statusColor(context, reading.status),
        ),
        title: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            '${reading.glucoseValue.toStringAsFixed(0)} ${GlucoseUnitConverter.label(reading.unit)}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        subtitle: Text(
          '${_contextLabel(reading.measurementContext)} • ${_dateLabel(reading.measurementDateTime)}',
        ),
        trailing: _GlucoseStatusChip(status: reading.status),
      ),
    );
  }
}

class _GlucoseStatusChip extends StatelessWidget {
  const _GlucoseStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final details = _statusDetails(status);
    return AppStatusChip(label: details.$1, icon: details.$2, tone: details.$3);
  }
}

(String, IconData, AppStatusTone) _statusDetails(String status) =>
    switch (status) {
      'Low' => ('منخفض', Icons.arrow_downward_rounded, AppStatusTone.critical),
      'High' => ('مرتفع', Icons.arrow_upward_rounded, AppStatusTone.warning),
      _ => ('ضمن النطاق', Icons.check_rounded, AppStatusTone.positive),
    };

Color _statusColor(BuildContext context, String status) => switch (status) {
  'Low' => AppHealthColors.low(context),
  'High' => AppHealthColors.high(context),
  _ => AppHealthColors.normal(context),
};

String _contextLabel(String value) => switch (value) {
  'BeforeMeal' => 'قبل الوجبة',
  'AfterMeal' => 'بعد الوجبة',
  'Fasting' => 'صائم',
  'BeforeSleep' => 'قبل النوم',
  'Random' => 'عشوائي',
  _ => 'عام',
};

String _trendLabel(String value) => switch (value) {
  'Improving' => 'تحسن',
  'Worsening' => 'تراجع',
  'Stable' => 'مستقر',
  _ => 'غير كافٍ',
};

String _dateLabel(DateTime value) {
  final local = value.toLocal();
  return '${local.day}/${local.month}/${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
