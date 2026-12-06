import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/medication_models.dart';
import '../data/medication_repository.dart';
import 'medication_actions.dart';

final medicationRepositoryProvider = Provider(
  (ref) => MedicationRepository(ref.watch(apiClientProvider)),
);
final medicationsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(medicationRepositoryProvider).getAll(),
);
final adherenceProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(medicationRepositoryProvider).adherence(),
);

class MedicationsPage extends ConsumerWidget {
  const MedicationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meds = ref.watch(medicationsProvider);
    final adherence = ref.watch(adherenceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأدوية'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () {
              ref.invalidate(medicationsProvider);
              ref.invalidate(adherenceProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة دواء'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              wide ? 32 : 18,
              18,
              wide ? 32 : 18,
              96,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader(
                        title: 'التزامك بالعلاج',
                        subtitle: 'ملخص الجرعات المسجلة خلال الفترة',
                      ),
                      const SizedBox(height: 10),
                      adherence.when(
                        loading: () => const Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child: LinearProgressIndicator(),
                          ),
                        ),
                        error: (_, _) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.cloud_off_rounded),
                            title: const Text(
                              'تعذر تحميل ملخص الالتزام الدوائي.',
                            ),
                            trailing: IconButton(
                              tooltip: 'إعادة المحاولة',
                              onPressed: () =>
                                  ref.invalidate(adherenceProvider),
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ),
                        ),
                        data: (value) => _AdherenceCard(value: value),
                      ),
                      const SizedBox(height: 24),
                      const SectionHeader(
                        title: 'قائمة الأدوية',
                        subtitle: 'تفاصيل الجرعات والجداول الحالية',
                      ),
                      const SizedBox(height: 10),
                      meds.when(
                        loading: () => const AppLoadingState(
                          label: 'جارٍ تحميل الأدوية...',
                        ),
                        error: (_, _) => AppErrorState(
                          message: 'تعذر تحميل قائمة الأدوية.',
                          onRetry: () => ref.invalidate(medicationsProvider),
                        ),
                        data: (items) {
                          if (items.isEmpty) {
                            return const AppEmptyState(
                              icon: Icons.medication_outlined,
                              title: 'لا توجد أدوية مضافة',
                              message:
                                  'أضف أول دواء لتبدأ بتنظيم قائمة العلاج.',
                            );
                          }
                          return Column(
                            children: [
                              for (final medication in items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _MedicationCard(
                                    medication: medication,
                                    onChanged: () {
                                      ref.invalidate(medicationsProvider);
                                      ref.invalidate(adherenceProvider);
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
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

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final dose = TextEditingController();
    final instructions = TextEditingController();

    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('إضافة دواء'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدواء',
                    prefixIcon: Icon(Icons.medication_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dose,
                  decoration: const InputDecoration(
                    labelText: 'الجرعة',
                    prefixIcon: Icon(Icons.straighten_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructions,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'التعليمات',
                    prefixIcon: Icon(Icons.notes_outlined),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.check_rounded),
              label: const Text('حفظ'),
            ),
          ],
        ),
      );

      if (ok != true || name.text.trim().isEmpty) return;
      await ref
          .read(medicationRepositoryProvider)
          .create(
            name.text.trim(),
            dose.text.trim().isEmpty ? null : dose.text.trim(),
            instructions.text.trim().isEmpty ? null : instructions.text.trim(),
          );
      ref.invalidate(medicationsProvider);
      ref.invalidate(adherenceProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تمت إضافة الدواء.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إضافة الدواء. حاول مرة أخرى.')),
        );
      }
    } finally {
      name.dispose();
      dose.dispose();
      instructions.dispose();
    }
  }
}

class _AdherenceCard extends StatelessWidget {
  const _AdherenceCard({required this.value});

  final MedicationAdherence value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percentage = value.percentage.clamp(0, 100);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const AppIconContainer(
                  icon: Icons.fact_check_outlined,
                  size: 48,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الالتزام الدوائي',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'آخر ${value.days} أيام',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${value.percentage.toStringAsFixed(0)}%',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percentage / 100,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${value.taken} من ${value.total} جرعة مسجلة',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicationCard extends ConsumerStatefulWidget {
  const _MedicationCard({required this.medication, required this.onChanged});

  final Medication medication;
  final VoidCallback onChanged;

  @override
  ConsumerState<_MedicationCard> createState() => _MedicationCardState();
}

class _MedicationCardState extends ConsumerState<_MedicationCard> {
  bool _updatingStatus = false;

  @override
  Widget build(BuildContext context) {
    final medication = widget.medication;
    final theme = Theme.of(context);
    final activeSchedules = medication.schedules
        .where((schedule) => schedule.isActive)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconContainer(
                  icon: Icons.medication_rounded,
                  color: medication.isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medication.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (medication.dosage?.isNotEmpty == true) ...[
                        const SizedBox(height: 3),
                        Text(
                          medication.dosage!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppStatusChip(
                  label: medication.isActive ? 'نشط' : 'متوقف',
                  icon: medication.isActive
                      ? Icons.check_rounded
                      : Icons.pause_rounded,
                  tone: medication.isActive
                      ? AppStatusTone.positive
                      : AppStatusTone.neutral,
                ),
              ],
            ),
            if (medication.instructions?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(
                medication.instructions!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (activeSchedules.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final schedule in activeSchedules)
                    AppStatusChip(
                      label:
                          '${_timeLabel(schedule.time)} • ${schedule.frequency}',
                      icon: Icons.schedule_rounded,
                    ),
                ],
              )
            else
              Text(
                'لا يوجد جدول نشط',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    medication.isActive ? 'الدواء فعال' : 'الدواء متوقف',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Switch.adaptive(
                  value: medication.isActive,
                  onChanged: _updatingStatus ? null : _setStatus,
                ),
              ],
            ),
            const SizedBox(height: 6),
            MedicationActions(
              medicationId: medication.id,
              onChanged: widget.onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setStatus(bool active) async {
    setState(() => _updatingStatus = true);
    try {
      await ref
          .read(medicationRepositoryProvider)
          .setStatus(widget.medication.id, active);
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(active ? 'تم تفعيل الدواء.' : 'تم إيقاف الدواء.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث حالة الدواء.')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  static String _timeLabel(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;
}
