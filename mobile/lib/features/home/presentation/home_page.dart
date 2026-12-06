import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../../admin/presentation/admin_dashboard_page.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../doctor/presentation/doctor_dashboard_page.dart';
import '../../glucose/presentation/add_glucose_page.dart';
import '../../health_reports/presentation/health_reports_page.dart';
import '../../medications/presentation/medications_page.dart';
import '../../notifications/presentation/notifications_page.dart';
import '../../profile/presentation/profile_page.dart';
import 'patient_dashboard_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authControllerProvider).role;
    if (role == 'Doctor') return const DoctorDashboardPage();
    if (role == 'Admin') return const AdminDashboardPage();

    final unreadCount = ref
        .watch(notificationsProvider)
        .maybeWhen(
          data: (items) => items.where((item) => !item.isRead).length,
          orElse: () => 0,
        );
    return _PatientHome(
      unreadCount: unreadCount,
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
    );
  }
}

class _PatientHome extends StatefulWidget {
  const _PatientHome({required this.unreadCount, required this.onLogout});

  final int unreadCount;
  final VoidCallback onLogout;

  @override
  State<_PatientHome> createState() => _PatientHomeState();
}

class _PatientHomeState extends State<_PatientHome> {
  int _index = 0;

  List<Widget> get _pages => const [
    PatientDashboardPage(),
    HealthReportsPage(),
    MedicationsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = _pages;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: _index == 0
          ? AppBar(
              titleSpacing: 18,
              title: Row(
                children: [
                  AppIconContainer(
                    icon: Icons.water_drop_rounded,
                    color: theme.colorScheme.primary,
                    size: 38,
                    iconSize: 21,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'صحتي',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              actions: [
                Semantics(
                  label: widget.unreadCount == 0
                      ? 'الإشعارات'
                      : 'الإشعارات، ${widget.unreadCount} غير مقروءة',
                  child: Badge(
                    isLabelVisible: widget.unreadCount > 0,
                    label: Text(
                      widget.unreadCount > 99
                          ? '99+'
                          : widget.unreadCount.toString(),
                    ),
                    child: IconButton(
                      tooltip: widget.unreadCount == 0
                          ? 'الإشعارات'
                          : 'الإشعارات، ${widget.unreadCount} غير مقروءة',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationsPage(),
                        ),
                      ),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'تسجيل الخروج',
                  onPressed: widget.onLogout,
                  icon: const Icon(Icons.logout_rounded),
                ),
                const SizedBox(width: 6),
              ],
            )
          : null,
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('الرئيسية'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assessment_outlined),
                  selectedIcon: Icon(Icons.assessment_rounded),
                  label: Text('التقارير'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.medication_outlined),
                  selectedIcon: Icon(Icons.medication_rounded),
                  label: Text('الأدوية'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: Text('الملف'),
                ),
              ],
            ),
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'إضافة قراءة سكر',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AddGlucosePage())),
        child: const Icon(Icons.add_rounded),
      ),
      floatingActionButtonLocation: wide
          ? FloatingActionButtonLocation.endFloat
          : FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: wide
          ? null
          : AppBottomNavigation(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: const [
                AppNavigationDestination(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: 'الرئيسية',
                ),
                AppNavigationDestination(
                  icon: Icons.assessment_outlined,
                  selectedIcon: Icons.assessment_rounded,
                  label: 'التقارير',
                ),
                AppNavigationDestination(
                  icon: Icons.medication_outlined,
                  selectedIcon: Icons.medication_rounded,
                  label: 'الأدوية',
                ),
                AppNavigationDestination(
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: 'الملف',
                ),
              ],
            ),
    );
  }
}
