import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';

final notificationRepositoryProvider = Provider(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);
final notificationsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(notificationRepositoryProvider).get(),
);

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _markingAll = false;
  final Set<String> _markingIds = {};

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          state.maybeWhen(
            data: (items) {
              final unread = items.any((item) => !item.isRead);
              return TextButton.icon(
                onPressed: !unread || _markingAll ? null : _readAll,
                icon: _markingAll
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('تحديد الكل كمقروء'),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: state.when(
        loading: () => const AppLoadingState(label: 'جارٍ تحميل الإشعارات...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل الإشعارات.',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (items) {
          final unread = items.where((item) => !item.isRead).length;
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
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'الإشعارات',
                            subtitle: unread == 0
                                ? 'أنت على اطلاع بكل المستجدات'
                                : '$unread إشعار غير مقروء',
                          ),
                          const SizedBox(height: 14),
                          if (items.isEmpty)
                            const AppEmptyState(
                              icon: Icons.notifications_none_rounded,
                              title: 'لا توجد إشعارات',
                              message:
                                  'ستظهر هنا رسائل المتابعة والتنبيهات الجديدة.',
                            )
                          else
                            for (final item in items)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _NotificationCard(
                                  item: item,
                                  isWorking: _markingIds.contains(item.id),
                                  onTap: item.isRead
                                      ? null
                                      : () => _readOne(item),
                                ),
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

  Future<void> _readAll() async {
    setState(() => _markingAll = true);
    try {
      await ref.read(notificationRepositoryProvider).readAll();
      ref.invalidate(notificationsProvider);
    } catch (_) {
      if (mounted) _showError('تعذر تحديث الإشعارات. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _readOne(AppNotification item) async {
    setState(() => _markingIds.add(item.id));
    try {
      await ref.read(notificationRepositoryProvider).read(item.id);
      ref.invalidate(notificationsProvider);
    } catch (_) {
      if (mounted) _showError('تعذر تحديث الإشعار. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _markingIds.remove(item.id));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.isWorking,
    required this.onTap,
  });

  final AppNotification item;
  final bool isWorking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: item.isRead ? null : theme.colorScheme.surfaceContainerLow,
      child: ListTile(
        onTap: isWorking ? null : onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: AppIconContainer(
          icon: item.isRead
              ? Icons.notifications_none_rounded
              : Icons.notifications_active_rounded,
          color: item.isRead
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.primary,
          size: 48,
        ),
        title: Text(
          item.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.body,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                _dateLabel(item.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        trailing: isWorking
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : item.isRead
            ? null
            : const AppStatusChip(
                label: 'جديد',
                icon: Icons.circle,
                tone: AppStatusTone.info,
              ),
      ),
    );
  }

  static String _dateLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
