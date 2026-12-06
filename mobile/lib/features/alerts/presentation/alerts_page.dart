import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/alert_repository.dart';

final alertRepositoryProvider = Provider(
  (ref) => AlertRepository(ref.watch(apiClientProvider)),
);
final alertsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(alertRepositoryProvider).all(),
);

class AlertsPage extends ConsumerWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('التنبيهات'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(alertsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: alerts.when(
        loading: () => const AppLoadingState(label: 'جارٍ تحميل التنبيهات...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل التنبيهات.',
          onRetry: () => ref.invalidate(alertsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'لا توجد تنبيهات',
              message: 'ستظهر التنبيهات الجديدة هنا.',
            );
          }

          final unreadCount = items.where((item) => !item.read).length;
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 820;
              return ListView(
                padding: EdgeInsets.all(wide ? 26 : 16),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'تنبيهاتك',
                            subtitle: unreadCount == 0
                                ? 'جميع التنبيهات مقروءة'
                                : '$unreadCount تنبيه غير مقروء',
                          ),
                          const SizedBox(height: 14),
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AlertCard(item: item),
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

class _AlertCard extends ConsumerStatefulWidget {
  const _AlertCard({required this.item});

  final AlertItem item;

  @override
  ConsumerState<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends ConsumerState<_AlertCard> {
  bool _markingRead = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final (label, icon, tone) = _severity(item.severity);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconContainer(icon: icon, color: tone, size: 44, iconSize: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.message,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: item.read
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!item.read) ...[
                        const SizedBox(width: 8),
                        Semantics(
                          label: 'غير مقروء',
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppStatusChip(
                        label: label,
                        icon: icon,
                        tone: item.severity.toLowerCase() == 'critical'
                            ? AppStatusTone.critical
                            : AppStatusTone.warning,
                      ),
                      Text(
                        _formatDateTime(item.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (!item.read) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _markingRead ? null : _markRead,
                      icon: _markingRead
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.done_rounded, size: 18),
                      label: Text(
                        _markingRead ? 'جارٍ التحديث...' : 'وضع كمقروء',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, IconData, Color) _severity(String severity) {
    final normalized = severity.toLowerCase();
    if (normalized == 'critical' || normalized == 'high') {
      return (
        normalized == 'critical' ? 'حرج' : 'مرتفع',
        Icons.warning_amber_rounded,
        AppHealthColors.low(context),
      );
    }
    if (normalized == 'medium' || normalized == 'moderate') {
      return (
        'متوسط',
        Icons.info_outline_rounded,
        AppHealthColors.high(context),
      );
    }
    if (normalized == 'low') {
      return (
        'منخفض',
        Icons.info_outline_rounded,
        AppHealthColors.normal(context),
      );
    }
    return (
      severity,
      Icons.notifications_active_outlined,
      AppHealthColors.normal(context),
    );
  }

  String _formatDateTime(DateTime value) {
    final date =
        '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';
    final time =
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
    return '$date • $time';
  }

  Future<void> _markRead() async {
    setState(() => _markingRead = true);
    try {
      await ref.read(alertRepositoryProvider).read(widget.item.id);
      ref.invalidate(alertsProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث التنبيه. حاول مرة أخرى.')),
        );
      }
    } finally {
      if (mounted) setState(() => _markingRead = false);
    }
  }
}
