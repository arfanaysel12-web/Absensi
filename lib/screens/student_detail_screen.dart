import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';
import '../providers/attendance_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/attendance_tile.dart';
import '../widgets/gradient_avatar.dart';
import '../widgets/progress_ring.dart';
import '../widgets/shift_up.dart';
import '../widgets/status_chip.dart';
import 'face_registration_screen.dart';

class StudentDetailScreen extends StatelessWidget {
  final String studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();
    final student = provider.studentById(studentId)!;
    final records = provider.recordsOfStudent(studentId);
    final todayRecord = provider.todayRecordOf(studentId);

    final hadir = records.where((r) => r.status == AttendanceStatus.hadir).length;
    final terlambat = records.where((r) => r.status == AttendanceStatus.terlambat).length;
    final izin = records.where((r) => r.status == AttendanceStatus.izin).length;
    final alfa = records.where((r) => r.status == AttendanceStatus.alfa).length;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 210,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.transparent,
            leadingWidth: 60,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.navyGradient),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GradientAvatar(initials: student.initials, size: 76, fontSize: 26),
                      const SizedBox(height: 12),
                      Text(
                        student.name,
                        style: const TextStyle(color: AppColors.white, fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${student.className} • NIS ${student.nis}',
                        style: TextStyle(color: AppColors.white.withValues(alpha: 0.65), fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 130),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _faceStatusCard(context, student.faceRegistered, student),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _infoCard(context, 'Kehadiran', '${(student.attendanceRate * 100).round()}%', Icons.donut_large_rounded, AppColors.success)),
                    const SizedBox(width: 12),
                    Expanded(child: _infoCard(context, 'Hari Ini', todayRecord != null ? AttendanceRecord.labelOf(todayRecord.status) : '-', Icons.today_rounded, AppColors.blue600)),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Rekap Semester', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _rekapRow(context, 'Hadir', '$hadir', AppColors.success),
                _rekapRow(context, 'Terlambat', '$terlambat', AppColors.warning),
                _rekapRow(context, 'Izin', '$izin', AppColors.info),
                _rekapRow(context, 'Alfa', '$alfa', AppColors.danger),
                const SizedBox(height: 22),
                Text('Riwayat Absensi', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (records.isEmpty)
                  Text('Belum ada riwayat.', style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5)))
                else
                  ...records.take(10).map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AttendanceTile(record: r, showDate: true),
                      )),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _faceStatusCard(BuildContext context, bool registered, Student student) {
    return ShiftUp(
      dy: 40,
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: registered ? AppColors.cyanGradient : LinearGradient(colors: [AppColors.warning.withValues(alpha: .92), AppColors.danger.withValues(alpha: .88)]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: (registered ? AppColors.cyan500 : AppColors.warning).withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          ProgressRing(value: registered ? 1 : 0.25, size: 64, strokeWidth: 6, centerText: registered ? 'OK' : '!'),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  registered ? 'Wajah Terdaftar' : 'Wajah Belum Terdaftar',
                  style: const TextStyle(color: AppColors.white, fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  registered ? 'Siswa dapat absen via Face ID' : 'Daftarkan wajah untuk absensi Face ID',
                  style: TextStyle(color: AppColors.white.withValues(alpha: 0.8), fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (!registered)
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => FaceRegistrationScreen(studentName: student.name, studentId: student.id),
                ));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Daftar',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.blue600),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _infoCard(BuildContext context, String label, String value, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: BorderRadius.circular(19),
        boxShadow: AppColors.softShadow(context),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5))),
              const SizedBox(height: 2),
              Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rekapRow(BuildContext context, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: AppColors.navy900.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Icon(Icons.circle, size: 8, color: color),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const Spacer(),
            StatusChip(status: AttendanceStatus.values.firstWhere((s) => AttendanceRecord.labelOf(s) == label)),
            const SizedBox(width: 10),
            Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }
}
