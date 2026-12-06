import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/admin_repository.dart';

final adminRepositoryProvider = Provider(
  (ref) => AdminRepository(ref.watch(apiClientProvider)),
);
final adminSummaryProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(adminRepositoryProvider).summary(),
);
final approvalsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(adminRepositoryProvider).approvals(),
);

class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(adminSummaryProvider);
    final approvals = ref.watch(approvalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الإدارة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: () {
              ref.invalidate(adminSummaryProvider);
              ref.invalidate(approvalsProvider);
            },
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
      body: summary.when(
        loading: () =>
            const AppLoadingState(label: 'جارٍ تحميل مؤشرات الإدارة...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل مؤشرات الإدارة.',
          onRetry: () => ref.invalidate(adminSummaryProvider),
        ),
        data: (value) => LayoutBuilder(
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
                          'مرحبًا بك في لوحة الإدارة',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'نظرة عامة على نشاط المنصة والطلبات المعلقة',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 18),
                        _AdminMetrics(summary: value),
                        const SizedBox(height: 24),
                        const SectionHeader(
                          title: 'طلبات اعتماد الأطباء',
                          subtitle: 'راجع بيانات التسجيل واتخذ الإجراء المناسب',
                        ),
                        const SizedBox(height: 10),
                        approvals.when(
                          loading: () => const AppLoadingState(
                            label: 'جارٍ تحميل الطلبات...',
                          ),
                          error: (_, _) => AppErrorState(
                            message: 'تعذر تحميل طلبات الاعتماد.',
                            onRetry: () => ref.invalidate(approvalsProvider),
                          ),
                          data: (items) {
                            if (items.isEmpty) {
                              return const AppEmptyState(
                                icon: Icons.verified_user_outlined,
                                title: 'لا توجد طلبات معلقة',
                                message: 'لا توجد طلبات اعتماد جديدة حاليًا.',
                              );
                            }
                            return Column(
                              children: [
                                for (final item in items)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _ApprovalCard(item: item),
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
      ),
    );
  }
}

class _AdminMetrics extends StatelessWidget {
  const _AdminMetrics({required this.summary});

  final AdminSummary summary;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _AdminMetric('المرضى', summary.patients, Icons.groups_rounded),
      _AdminMetric('الأطباء', summary.doctors, Icons.medical_services_rounded),
      _AdminMetric(
        'طلبات معلقة',
        summary.pending,
        Icons.pending_actions_rounded,
        AppHealthColors.high(context),
      ),
      _AdminMetric(
        'تنبيهات غير مقروءة',
        summary.alerts,
        Icons.notifications_active_outlined,
        AppHealthColors.low(context),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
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

class _AdminMetric {
  const _AdminMetric(this.title, this.value, this.icon, [this.color]);

  final String title;
  final int value;
  final IconData icon;
  final Color? color;
}

class _ApprovalCard extends ConsumerStatefulWidget {
  const _ApprovalCard({required this.item});

  final DoctorApproval item;

  @override
  ConsumerState<_ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends ConsumerState<_ApprovalCard> {
  String? _processing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.medical_services_outlined,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (item.email.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          item.email,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppStatusChip(
                            label: item.license,
                            icon: Icons.badge_outlined,
                          ),
                          if (item.specialization?.isNotEmpty == true)
                            AppStatusChip(
                              label: item.specialization!,
                              icon: Icons.local_hospital_outlined,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _processing == null
                      ? () => _review(approve: true)
                      : null,
                  icon: _processing == 'approve'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _processing == 'approve' ? 'جارٍ الاعتماد...' : 'اعتماد',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _processing == null
                      ? () => _review(approve: false)
                      : null,
                  icon: _processing == 'reject'
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.close_rounded),
                  label: Text(
                    _processing == 'reject' ? 'جارٍ الرفض...' : 'رفض',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _review({required bool approve}) async {
    final action = approve ? 'approve' : 'reject';
    setState(() => _processing = action);
    try {
      final repository = ref.read(adminRepositoryProvider);
      if (approve) {
        await repository.approve(widget.item.id);
      } else {
        await repository.reject(widget.item.id, 'تم الرفض من الإدارة');
      }

      ref.invalidate(approvalsProvider);
      ref.invalidate(adminSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approve ? 'تم اعتماد الطبيب.' : 'تم رفض الطلب.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تنفيذ الإجراء. حاول مرة أخرى.')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = null);
    }
  }
}
