import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/doctor_models.dart';
import '../data/doctor_repository.dart';
import 'doctor_patient_page.dart';

final doctorRepositoryProvider = Provider(
  (ref) => DoctorRepository(ref.watch(apiClientProvider)),
);
final doctorPatientsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(doctorRepositoryProvider).patients(),
);

class DoctorDashboardPage extends ConsumerWidget {
  const DoctorDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(doctorPatientsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الطبيب'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(doctorPatientsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: state.when(
        loading: () => const AppLoadingState(label: 'جارٍ تحميل مرضاك...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل قائمة المرضى.',
          onRetry: () => ref.invalidate(doctorPatientsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.groups_outlined,
              title: 'لا يوجد مرضى مرتبطون بك',
              message: 'ستظهر هنا قائمة المرضى بعد ربطهم بحسابك.',
            );
          }

          final alertCount = items.fold<int>(
            0,
            (sum, patient) => sum + patient.unreadAlerts,
          );
          final highPriority = items
              .where((patient) => patient.priority == 'High')
              .length;
          final followUp = items
              .where((patient) => patient.priority != 'Low')
              .length;

          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  wide ? 32 : 18,
                  18,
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
                          Text(
                            'مساء الخير',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ملخص متابعة المرضى المرتبطين بك',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 18),
                          _DoctorSummary(
                            patients: items.length,
                            alerts: alertCount,
                            highPriority: highPriority,
                            followUp: followUp,
                          ),
                          const SizedBox(height: 24),
                          const SectionHeader(
                            title: 'المرضى',
                            subtitle: 'مرتّبون حسب أولوية المتابعة',
                          ),
                          const SizedBox(height: 10),
                          for (final patient in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _PatientCard(patient: patient),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _DoctorSummary extends StatelessWidget {
  const _DoctorSummary({
    required this.patients,
    required this.alerts,
    required this.highPriority,
    required this.followUp,
  });

  final int patients;
  final int alerts;
  final int highPriority;
  final int followUp;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _DoctorMetric('المرضى', patients, Icons.groups_rounded, null),
      _DoctorMetric(
        'تنبيهات غير مقروءة',
        alerts,
        Icons.notifications_active_outlined,
        AppHealthColors.high(context),
      ),
      _DoctorMetric(
        'أولوية عالية',
        highPriority,
        Icons.priority_high_rounded,
        AppHealthColors.low(context),
      ),
      _DoctorMetric(
        'يحتاجون متابعة',
        followUp,
        Icons.assignment_late_outlined,
        AppHealthColors.high(context),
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
              value: metric.value.toString(),
              icon: metric.icon,
              color: metric.color,
            );
          },
        );
      },
    );
  }
}

class _DoctorMetric {
  const _DoctorMetric(this.title, this.value, this.icon, this.color);

  final String title;
  final int value;
  final IconData icon;
  final Color? color;
}

class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.patient});

  final DoctorPatient patient;

  @override
  Widget build(BuildContext context) {
    final priority = _priorityDetails(patient.priority);
    final trend = _trendDetails(patient.trend);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DoctorPatientPage(patientId: patient.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    child: Text(
                      patient.name.isEmpty
                          ? '?'
                          : patient.name.characters.first,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      patient.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppStatusChip(
                    label: priority.$1,
                    icon: priority.$2,
                    tone: priority.$3,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _PatientMetric(
                    label: 'آخر قراءة',
                    value: _value(patient.lastReading),
                    suffix: 'mg/dL',
                    icon: Icons.water_drop_outlined,
                  ),
                  _PatientMetric(
                    label: 'متوسط 7 أيام',
                    value: _value(patient.average),
                    suffix: 'mg/dL',
                    icon: Icons.show_chart_rounded,
                  ),
                  _PatientMetric(
                    label: 'ضمن النطاق',
                    value: _percentage(patient.inRange),
                    suffix: '%',
                    icon: Icons.check_circle_outline_rounded,
                  ),
                  _PatientMetric(
                    label: 'الاتجاه',
                    value: trend.$1,
                    icon: trend.$2,
                    tone: trend.$3,
                  ),
                  if (patient.stability != null)
                    _PatientMetric(
                      label: 'الاستقرار',
                      value: _percentage(patient.stability),
                      suffix: '%',
                      icon: Icons.equalizer_rounded,
                    ),
                  _PatientMetric(
                    label: 'تنبيهات غير مقروءة',
                    value: patient.unreadAlerts.toString(),
                    icon: Icons.notifications_active_outlined,
                    tone: patient.unreadAlerts > 0
                        ? AppStatusTone.warning
                        : AppStatusTone.neutral,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _value(double? value) =>
      value == null ? '—' : value.toStringAsFixed(0);

  static String _percentage(double? value) =>
      value == null ? '—' : value.toStringAsFixed(0);
}

class _PatientMetric extends StatelessWidget {
  const _PatientMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.suffix,
    this.tone = AppStatusTone.neutral,
  });

  final String label;
  final String value;
  final String? suffix;
  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      AppStatusTone.positive => AppHealthColors.normal(context),
      AppStatusTone.warning => AppHealthColors.high(context),
      AppStatusTone.critical => AppHealthColors.low(context),
      AppStatusTone.info => Theme.of(context).colorScheme.secondary,
      AppStatusTone.neutral => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  suffix == null ? value : '$value $suffix',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

(String, IconData, AppStatusTone) _priorityDetails(String priority) =>
    switch (priority) {
      'High' => (
        'أولوية عالية',
        Icons.priority_high_rounded,
        AppStatusTone.critical,
      ),
      'Medium' => ('متابعة', Icons.schedule_rounded, AppStatusTone.warning),
      _ => ('مستقر', Icons.check_rounded, AppStatusTone.positive),
    };

(String, IconData, AppStatusTone) _trendDetails(
  String trend,
) => switch (trend) {
  'Improving' => ('تحسن', Icons.trending_down_rounded, AppStatusTone.positive),
  'Worsening' => ('تراجع', Icons.trending_up_rounded, AppStatusTone.warning),
  'Stable' => ('مستقر', Icons.trending_flat_rounded, AppStatusTone.info),
  _ => ('غير كافٍ', Icons.help_outline_rounded, AppStatusTone.neutral),
};
