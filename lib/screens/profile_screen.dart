import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/attendance_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final provider = context.watch<AttendanceProvider>();
    final user = auth.user!;

    return Scaffold(
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 130),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 20, 18, 30),
              decoration: BoxDecoration(
                gradient: AppColors.navyGradient,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.cyan400.withValues(alpha: 0.5), width: 2)),
                        child: Container(
                          width: 86,
                          height: 86,
                          decoration: const BoxDecoration(gradient: AppColors.cyanGradient, shape: BoxShape.circle),
                          child: Center(
                            child: Text(user.initials, style: const TextStyle(color: AppColors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 4,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle, border: Border.all(color: AppColors.navy800, width: 2.5)),
                          child: const Icon(Icons.check_rounded, size: 13, color: AppColors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(user.name, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(user.email, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12.5)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cyan500.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cyan400.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_roleIcon(user.role), size: 14, color: AppColors.cyan400),
                        const SizedBox(width: 7),
                        Text(user.roleLabel.toUpperCase(), style: const TextStyle(color: AppColors.cyan400, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -18),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    if (!auth.isStudent)
                      _statRow(context, provider.students.length.toString(), '${provider.records.length}', 'Siswa', 'Total Absensi')
                    else
                      _studentStat(context, provider, auth.user!.studentId!),
                    const SizedBox(height: 18),
                    _settingsCard(
                      context,
                      title: 'Tampilan',
                      items: [
                        _toggleItem(
                          context,
                          icon: Icons.dark_mode_outlined,
                          color: AppColors.info,
                          label: 'Dark Mode',
                          value: themeProvider.isDark,
                          onChanged: (_) => themeProvider.toggle(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _settingsCard(
                      context,
                      title: 'Lainnya',
                      items: [
                        _menuItem(context, icon: Icons.notifications_none_rounded, color: AppColors.warning, label: 'Notifikasi', trailing: Switch(value: true, onChanged: (_) {}, activeThumbColor: AppColors.blue600)),
                        _menuItem(context, icon: Icons.language_rounded, color: AppColors.success, label: 'Bahasa', trailingText: 'Indonesia'),
                        _menuItem(context, icon: Icons.help_outline_rounded, color: AppColors.info, label: 'Bantuan & Dukungan'),
                        _menuItem(context, icon: Icons.info_outline_rounded, color: AppColors.cyan500, label: 'Tentang Attendify', trailingText: 'v1.0.0'),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _logoutButton(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _roleIcon(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Icons.shield_rounded;
      case UserRole.guru:
        return Icons.school_rounded;
      case UserRole.siswa:
        return Icons.face_retouching_natural_rounded;
    }
  }

  Widget _studentStat(BuildContext context, AttendanceProvider provider, String studentId) {
    final records = provider.recordsOfStudent(studentId);
    final hadir = records.where((r) => r.status == AttendanceStatus.hadir).length;
    final rate = records.isEmpty ? 0 : hadir / records.length;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow(context),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _statBlock(context, '${(rate * 100).round()}%', 'Kehadiran'),
          _verticalDivider(context),
          _statBlock(context, records.length.toString(), 'Total Hari'),
          _verticalDivider(context),
          _statBlock(context, '$hadir', 'Hadir'),
        ],
      ),
    );
  }

  Widget _statRow(BuildContext context, String v1, String v2, String l1, String l2) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow(context),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _statBlock(context, v1, l1),
          _verticalDivider(context),
          _statBlock(context, v2, l2),
        ],
      ),
    );
  }

  Widget _statBlock(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5))),
      ],
    );
  }

  Widget _verticalDivider(BuildContext context) {
    return Container(width: 1, height: 34, color: Theme.of(context).dividerTheme.color);
  }

  Widget _settingsCard(BuildContext context, {required String title, required List<Widget> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 9),
          child: Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.55))),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softShadow(context),
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  Widget _toggleItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          _itemIcon(icon, color),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          Switch(value: value, onChanged: onChanged, activeThumbColor: AppColors.blue600),
        ],
      ),
    );
  }

  Widget _menuItem(BuildContext context, {required IconData icon, required Color color, required String label, Widget? trailing, String? trailingText}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              _itemIcon(icon, color),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              if (trailing != null)
                trailing
              else if (trailingText != null)
                Row(
                  children: [
                    Text(trailingText, style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45))),
                    const SizedBox(width: 7),
                    Icon(Icons.chevron_right_rounded, size: 19, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.35)),
                  ],
                )
              else
                Icon(Icons.chevron_right_rounded, size: 19, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.35)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemIcon(IconData icon, Color color) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 19, color: color),
    );
  }

  Widget _logoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text('Keluar?', style: TextStyle(fontWeight: FontWeight.w800)),
            content: const Text('Kamu akan keluar dari akun Attendify.', style: TextStyle(fontSize: 13.5)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  context.read<AuthProvider>().logout();
                  Navigator.of(context).pushAndRemoveUntil(
                    PageRouteBuilder(
                      transitionDuration: const Duration(milliseconds: 400),
                      pageBuilder: (_, _, _) => const LoginScreen(),
                      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
                    ),
                    (route) => false,
                  );
                },
                style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                child: const Text('Keluar'),
              ),
            ],
          ),
        );
      },
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, size: 19, color: AppColors.danger),
            SizedBox(width: 9),
            Text('Keluar', style: TextStyle(color: AppColors.danger, fontSize: 14.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}



