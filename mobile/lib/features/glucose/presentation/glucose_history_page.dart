import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_states.dart';
import '../data/glucose_models.dart';
import '../data/glucose_unit_converter.dart';
import '../../home/presentation/patient_dashboard_controller.dart';

final glucoseHistoryProvider = FutureProvider.autoDispose
    .family<List<GlucoseReading>, int>(
      (ref, days) =>
          ref.watch(glucoseRepositoryProvider).getRecentReadings(days: days),
    );

class GlucoseHistoryPage extends ConsumerStatefulWidget {
  const GlucoseHistoryPage({super.key});

  @override
  ConsumerState<GlucoseHistoryPage> createState() => _GlucoseHistoryPageState();
}

class _GlucoseHistoryPageState extends ConsumerState<GlucoseHistoryPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final days = _days;
    final readings = ref.watch(glucoseHistoryProvider(days));

    return Scaffold(
      appBar: AppBar(title: const Text('سجل قراءات السكر')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 أيام')),
                ButtonSegment(value: 14, label: Text('14 يومًا')),
                ButtonSegment(value: 30, label: Text('30 يومًا')),
              ],
              selected: {days},
              onSelectionChanged: (selected) {
                setState(() => _days = selected.first);
              },
            ),
          ),
          Expanded(
            child: readings.when(
              loading: () =>
                  const AppLoadingState(label: 'جارٍ تحميل السجل...'),
              error: (_, _) => AppErrorState(
                message: 'تعذر تحميل سجل القراءات.',
                onRetry: () => ref.invalidate(glucoseHistoryProvider(days)),
              ),
              data: (items) => items.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.water_drop_outlined,
                      title: 'لا توجد قراءات في هذه الفترة',
                      message: 'جرّب فترة زمنية أخرى أو أضف قراءة جديدة.',
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(glucoseHistoryProvider(days));
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) => Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: _ReadingCard(items[index]),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard(this.reading);
  final GlucoseReading reading;

  @override
  Widget build(BuildContext context) {
    final details = _statusDetails(reading.status);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: AppIconContainer(
          icon: details.$2,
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
          '${_context(reading.measurementContext)} • ${_date(reading.measurementDateTime)}',
        ),
        trailing: AppStatusChip(
          label: details.$1,
          icon: details.$2,
          tone: details.$3,
        ),
      ),
    );
  }

  static String _context(String value) => switch (value) {
    'Fasting' => 'صائم',
    'BeforeMeal' => 'قبل الوجبة',
    'AfterMeal' => 'بعد الوجبة',
    'BeforeSleep' => 'قبل النوم',
    'Random' => 'عشوائي',
    _ => 'أخرى',
  };
  static (String, IconData, AppStatusTone) _statusDetails(String value) =>
      switch (value) {
        'Low' => (
          'منخفض',
          Icons.arrow_downward_rounded,
          AppStatusTone.critical,
        ),
        'High' => ('مرتفع', Icons.arrow_upward_rounded, AppStatusTone.warning),
        _ => ('ضمن النطاق', Icons.check_rounded, AppStatusTone.positive),
      };

  static Color _statusColor(BuildContext context, String value) =>
      switch (value) {
        'Low' => AppHealthColors.low(context),
        'High' => AppHealthColors.high(context),
        _ => AppHealthColors.normal(context),
      };
  static String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
