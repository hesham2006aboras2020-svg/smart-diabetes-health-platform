import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/health_report_repository.dart';

final healthReportRepositoryProvider = Provider(
  (ref) => HealthReportRepository(ref.watch(apiClientProvider)),
);
final healthReportsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(healthReportRepositoryProvider).all(),
);

class HealthReportsPage extends ConsumerStatefulWidget {
  const HealthReportsPage({super.key});

  @override
  ConsumerState<HealthReportsPage> createState() => _HealthReportsPageState();
}

class _HealthReportsPageState extends ConsumerState<HealthReportsPage> {
  bool _creating = false;

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(healthReportsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير الصحية'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(healthReportsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: reports.when(
        loading: () => const AppLoadingState(label: 'جارٍ تحميل التقارير...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل التقارير الصحية.',
          onRetry: () => ref.invalidate(healthReportsProvider),
        ),
        data: (items) => LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 820;
            return ListView(
              padding: EdgeInsets.all(wide ? 26 : 16),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(
                          title: 'تقاريرك الصحية',
                          subtitle: 'ملخصات محفوظة للفترات التي اخترتها',
                          action: FilledButton.icon(
                            onPressed: _creating ? null : _create,
                            icon: _creating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.add_chart_rounded),
                            label: Text(
                              _creating ? 'جارٍ الإنشاء...' : 'تقرير',
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (items.isEmpty)
                          const AppEmptyState(
                            icon: Icons.insert_chart_outlined_rounded,
                            title: 'لا توجد تقارير محفوظة',
                            message:
                                'أنشئ تقريرًا لتلخيص قراءاتك ضمن فترة محددة.',
                          )
                        else
                          for (final report in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ReportCard(report: report),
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

  Future<void> _create() async {
    final now = DateTime.now();
    final start = await showDatePicker(
      context: context,
      initialDate: now.subtract(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (start == null || !mounted) return;

    final end = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: start,
      lastDate: now,
    );
    if (end == null || !mounted) return;

    setState(() => _creating = true);
    try {
      await ref
          .read(healthReportRepositoryProvider)
          .create(
            start.toIso8601String().substring(0, 10),
            end.toIso8601String().substring(0, 10),
          );
      ref.invalidate(healthReportsProvider);
      if (mounted) _showMessage('تم إنشاء التقرير.');
    } catch (_) {
      if (mounted) _showMessage('تعذر إنشاء التقرير. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final HealthReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const AppIconContainer(
                  icon: Icons.date_range_rounded,
                  size: 44,
                  iconSize: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${report.startDate}  →  ${report.endDate}',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (report.stability != null)
                  AppStatusChip(
                    label: '${report.stability!.toStringAsFixed(0)}%',
                    icon: Icons.insights_rounded,
                    tone: AppStatusTone.info,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ReportMetric(
                  label: 'عدد القراءات',
                  value: report.number.toString(),
                  icon: Icons.monitor_heart_outlined,
                ),
                _ReportMetric(
                  label: 'المتوسط',
                  value: report.average?.toStringAsFixed(1) ?? '—',
                  icon: Icons.show_chart_rounded,
                ),
                _ReportMetric(
                  label: 'ضمن النطاق',
                  value: report.inRange == null
                      ? '—'
                      : '${report.inRange!.toStringAsFixed(0)}%',
                  icon: Icons.check_circle_outline_rounded,
                ),
                _ReportMetric(
                  label: 'الاتجاه',
                  value: report.trend,
                  icon: Icons.trending_up_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 130, maxWidth: 200),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              '$label: $value',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
