import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_states.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);
final profileProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(profileRepositoryProvider).get(),
);

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<ProfilePage> {
  final _name = TextEditingController();
  final _gender = TextEditingController();
  String? _dateOfBirth;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _gender.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي')),
      body: profile.when(
        loading: () =>
            const AppLoadingState(label: 'جارٍ تحميل الملف الشخصي...'),
        error: (_, _) => AppErrorState(
          message: 'تعذر تحميل الملف الشخصي.',
          onRetry: () => ref.invalidate(profileProvider),
        ),
        data: (value) {
          if (!_loaded) {
            _loaded = true;
            _name.text = value.fullName;
            _gender.text = value.gender ?? '';
            _dateOfBirth = value.dateOfBirth;
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 800;
              return ListView(
                padding: EdgeInsets.all(wide ? 28 : 18),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(wide ? 26 : 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          value.fullName,
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        Text(
                                          value.email,
                                          textDirection: TextDirection.ltr,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              TextField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'الاسم الكامل',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                readOnly: true,
                                initialValue: value.email,
                                textDirection: TextDirection.ltr,
                                decoration: const InputDecoration(
                                  labelText: 'البريد الإلكتروني',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _gender,
                                decoration: const InputDecoration(
                                  labelText: 'الجنس',
                                  prefixIcon: Icon(Icons.wc_outlined),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                leading: const Icon(
                                  Icons.calendar_month_outlined,
                                ),
                                title: Text(
                                  _dateOfBirth == null
                                      ? 'تاريخ الميلاد غير محدد'
                                      : 'تاريخ الميلاد: ${_dateOfBirth!}',
                                ),
                                trailing: const Icon(Icons.edit_calendar),
                                onTap: _saving ? null : _selectDate,
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: _saving ? null : _save,
                                icon: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined),
                                label: Text(
                                  _saving ? 'جارٍ الحفظ...' : 'حفظ التغييرات',
                                ),
                              ),
                            ],
                          ),
                        ),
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

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final current = _dateOfBirth == null
        ? DateTime(2000)
        : DateTime.tryParse(_dateOfBirth!) ?? DateTime(2000);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? now : current,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _dateOfBirth = picked.toIso8601String().substring(0, 10));
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _showMessage('أدخل الاسم الكامل.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .update(
            name,
            _dateOfBirth,
            _gender.text.trim().isEmpty ? null : _gender.text.trim(),
          );
      if (!mounted) return;
      _showMessage('تم حفظ التغييرات.');
      _loaded = false;
      ref.invalidate(profileProvider);
    } catch (_) {
      if (mounted) _showMessage('تعذر حفظ التغييرات. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
