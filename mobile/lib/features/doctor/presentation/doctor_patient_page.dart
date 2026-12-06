import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../data/doctor_models.dart';
import 'doctor_dashboard_page.dart';
import 'doctor_notes_page.dart';

final doctorPatientDetailsProvider = FutureProvider.autoDispose
    .family<DoctorPatientDetails, String>(
      (ref, patientId) =>
          ref.watch(doctorRepositoryProvider).details(patientId),
    );

class DoctorPatientPage extends ConsumerWidget {
  const DoctorPatientPage({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(doctorPatientDetailsProvider(patientId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('ملف المريض'),
        actions: [
          IconButton(
            tooltip: 'ملاحظات الطبيب',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DoctorNotesPage(patientId),
              ),
            ),
            icon: const Icon(Icons.note_alt_outlined),
          ),
        ],
      ),
      body: state.when(
        loading: () => const AppLoadingState(label: 'جارٍ تحميل ملف المريض...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل بيانات المريض.',
          onRetry: () =>
              ref.invalidate(doctorPatientDetailsProvider(patientId)),
        ),
        data: (patient) => LayoutBuilder(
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
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        patient.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        patient.email,
                                        textDirection: TextDirection.ltr,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SectionHeader(
                          title: 'ملخص المتابعة',
                          subtitle: 'المؤشرات المتاحة للفترة الحالية',
                        ),
                        const SizedBox(height: 12),
                        _PatientDetailsGrid(patient: patient),
                        const SizedBox(height: 18),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const AppIconContainer(
                                  icon: Icons.medication_outlined,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'الأدوية النشطة',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  patient.activeMeds.toString(),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DoctorNotesPage(patientId),
                            ),
                          ),
                          icon: const Icon(Icons.note_alt_outlined),
                          label: const Text('إضافة ملاحظة متابعة'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PatientDetailsGrid extends StatelessWidget {
  const _PatientDetailsGrid({required this.patient});

  final DoctorPatientDetails patient;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _DetailsMetric(
        'آخر قراءة',
        _value(patient.lastReading),
        'mg/dL',
        Icons.water_drop_outlined,
      ),
      _DetailsMetric(
        'متوسط 7 أيام',
        _value(patient.average),
        'mg/dL',
        Icons.show_chart_rounded,
      ),
      _DetailsMetric(
        'ضمن النطاق',
        _value(patient.inRange),
        '%',
        Icons.check_circle_outline_rounded,
      ),
      _DetailsMetric(
        'الاتجاه',
        _trend(patient.trend),
        null,
        Icons.trending_up_rounded,
      ),
      _DetailsMetric(
        'تنبيهات غير مقروءة',
        patient.unreadAlerts.toString(),
        null,
        Icons.notifications_active_outlined,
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

  static String _trend(String value) => switch (value) {
    'Improving' => 'تحسن',
    'Worsening' => 'تراجع',
    'Stable' => 'مستقر',
    _ => 'غير كافٍ',
  };
}

class _DetailsMetric {
  const _DetailsMetric(this.title, this.value, this.suffix, this.icon);

  final String title;
  final String value;
  final String? suffix;
  final IconData icon;
}
