import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/medication_repository.dart';

class MedicationActions extends ConsumerStatefulWidget {
  const MedicationActions({
    super.key,
    required this.medicationId,
    this.onChanged,
  });

  final String medicationId;
  final VoidCallback? onChanged;

  @override
  ConsumerState<MedicationActions> createState() => _MedicationActionsState();
}

class _MedicationActionsState extends ConsumerState<MedicationActions> {
  bool _working = false;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: _working ? null : () => _log('Taken'),
          icon: const Icon(Icons.check_rounded),
          label: const Text('تم تناولها'),
        ),
        OutlinedButton.icon(
          onPressed: _working ? null : () => _log('Missed'),
          icon: const Icon(Icons.remove_circle_outline_rounded),
          label: const Text('لم تُتناول'),
        ),
        OutlinedButton.icon(
          onPressed: _working ? null : _schedule,
          icon: const Icon(Icons.schedule_rounded),
          label: const Text('إضافة موعد'),
        ),
      ],
    );
  }

  Future<void> _log(String status) => _perform(() {
    final repository = MedicationRepository(ref.read(apiClientProvider));
    return repository.log(
      widget.medicationId,
      DateTime.now().toUtc().toIso8601String(),
      status,
    );
  }, status == 'Taken' ? 'تم تسجيل الجرعة.' : 'تم تسجيل الجرعة الفائتة.');

  Future<void> _schedule() async {
    final time = TextEditingController(text: '08:00:00');
    final frequency = TextEditingController(text: 'Daily');
    final start = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('إضافة موعد دواء'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: time,
                  decoration: const InputDecoration(
                    labelText: 'الوقت HH:mm:ss',
                    prefixIcon: Icon(Icons.schedule_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: frequency,
                  decoration: const InputDecoration(
                    labelText: 'التكرار',
                    prefixIcon: Icon(Icons.repeat_rounded),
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
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await _perform(
        () => MedicationRepository(ref.read(apiClientProvider)).addSchedule(
          widget.medicationId,
          time.text.trim(),
          frequency.text.trim(),
          start,
          null,
        ),
        'تمت إضافة الموعد.',
      );
    } finally {
      time.dispose();
      frequency.dispose();
    }
  }

  Future<void> _perform(
    Future<void> Function() action,
    String successMessage,
  ) async {
    setState(() => _working = true);
    try {
      await action();
      if (!mounted) return;
      widget.onChanged?.call();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تنفيذ الإجراء. حاول مرة أخرى.')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }
}
