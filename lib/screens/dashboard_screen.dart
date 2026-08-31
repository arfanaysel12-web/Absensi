import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../models/user_model.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/attendance_tile.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_header.dart';
import '../widgets/stat_card.dart';
import '../widgets/shift_up.dart';
import '../widgets/weekly_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final isStudent = auth.isStudent;

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.blue600,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 600));
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Header(user: user)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (isStudent) ..._studentContent(context, provider) else ..._staffContent(context, provider),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _staffContent(BuildContext context, AttendanceProvider provider) {
    final today = provider.recordsOn(DateTime.now());
    final hadir = provider.countByStatus(today, AttendanceStatus.hadir);
    final terlambat = provider.countByStatus(today, AttendanceStatus.terlambat);
    final izin = provider.countByStatus(today, AttendanceStatus.izin);
    final alfa = provider.countByStatus(today, AttendanceStatus.alfa);
    final rate = today.isEmpty ? 0.0 : (hadir + terlambat) / today.length;

    return [
      _TodaySummaryCard(
        rate: rate,
        total: today.length,
        present: hadir + terlambat,
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: StatCard(label: 'Hadir', value: '$hadir', icon: Icons.check_circle_rounded, color: AppColors.success)),
          const SizedBox(width: 12),
          Expanded(child: StatCard(label: 'Terlambat', value: '$terlambat', icon: Icons.schedule_rounded, color: AppColors.warning)),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: StatCard(label: 'Izin', value: '$izin', icon: Icons.event_busy_rounded, color: AppColors.info)),
          const SizedBox(width: 12),
          Expanded(child: StatCard(label: 'Alfa', value: '$alfa', icon: Icons.cancel_rounded, color: AppColors.danger)),
        ],
      ),
      const SizedBox(height: 20),
      WeeklyChart(provider: provider),
      const SizedBox(height: 22),
      SectionHeader(title: 'Aktivitas Terbaru', actionLabel: 'Lihat semua'),
      ...provider.recentRecords(limit: 6).map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AttendanceTile(record: r, showDate: true),
          )),
    ];
  }

  List<Widget> _studentContent(BuildContext context, AttendanceProvider provider) {
    final myRecord = provider.todayRecordOf('s01');
    final myRecords = provider.recordsOfStudent('s01').take(6).toList();
    final student = provider.studentById('s01');

    return [
      _StudentTodayCard(record: myRecord),
      const SizedBox(height: 16),
      _DigitalIdCard(rate: student?.attendanceRate ?? 0.9),
      const SizedBox(height: 22),
      SectionHeader(title: 'Riwayat Terakhir', actionLabel: 'Lihat semua'),
      if (myRecords.isEmpty)
        _emptyHistory()
      else
        ...myRecords.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AttendanceTile(record: r, showDate: true),
            )),
    ];
  }

  Widget _emptyHistory() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Icon(Icons.event_note_rounded, size: 40, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.3)),
          const SizedBox(height: 10),
          Text('Belum ada riwayat absensi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5))),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final AppUser user;

  const _Header({required this.user});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 14, 18, 26),
      decoration: BoxDecoration(
        gradient: AppColors.navyGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Center(
                  child: Text(
                    user.initials,
                    style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_greeting,',
                      style: TextStyle(color: AppColors.cyan400.withValues(alpha: 0.9), fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.white, fontSize: 16.5, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.notifications_none_rounded, color: AppColors.white, size: 21),
                  ),
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: AppColors.cyan400, shape: BoxShape.circle, border: Border.all(color: AppColors.navy800, width: 1.5)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.cyan400),
                const SizedBox(width: 7),
                Text(
                  DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                  style: const TextStyle(color: AppColors.white, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TodaySummaryCard extends StatelessWidget {
  final double rate;
  final int total;
  final int present;

  const _TodaySummaryCard({required this.rate, required this.total, required this.present});

  @override
  Widget build(BuildContext context) {
    return ShiftUp(
      dy: 52,
      child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue600.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          ProgressRing(value: rate, size: 96, strokeWidth: 8, centerText: '${(rate * 100).round()}%', caption: 'Hari ini'),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tingkat Kehadiran',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  '$present dari $total siswa',
                  style: const TextStyle(color: AppColors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.trending_up_rounded, size: 14, color: AppColors.white),
                      SizedBox(width: 5),
                      Text('+2% vs minggu lalu', style: TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StudentTodayCard extends StatelessWidget {
  final AttendanceRecord? record;

  const _StudentTodayCard({this.record});

  @override
  Widget build(BuildContext context) {
    final hasCheckedIn = record != null &&
        (record!.status == AttendanceStatus.hadir || record!.status == AttendanceStatus.terlambat);

    return ShiftUp(
      dy: 52,
      child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: hasCheckedIn ? AppColors.cyanGradient : LinearGradient(colors: [AppColors.warning.withValues(alpha: 0.9), AppColors.danger.withValues(alpha: 0.85)]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (hasCheckedIn ? AppColors.cyan500 : AppColors.warning).withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Absensi Hari Ini',
                style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  hasCheckedIn ? AttendanceRecord.labelOf(record!.status) : 'Belum Absen',
                  style: const TextStyle(color: AppColors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  hasCheckedIn ? Icons.check_circle_outline_rounded : Icons.access_time_rounded,
                  color: AppColors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 15),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasCheckedIn ? 'Check-in pukul ${record!.timeLabel}' : 'Kamu belum check-in hari ini',
                    style: const TextStyle(color: AppColors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasCheckedIn ? 'Metode ${AttendanceRecord.methodLabel(record!.method)}' : 'Gunakan QR atau Face Recognition',
                    style: TextStyle(color: AppColors.white.withValues(alpha: 0.75), fontSize: 12.5, fontWeight: FontWeight.w500),
                  ),
                 ],
               ),
             ],
           ),
         ],
       ),
       ),
     );
   }
 }

 class _DigitalIdCard extends StatelessWidget {
  final double rate;

  const _DigitalIdCard({required this.rate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow(context),
      ),
      child: Row(
        children: [
          ProgressRing(value: rate, size: 84, strokeWidth: 7, centerText: '${(rate * 100).round()}%', caption: 'Semester'),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekap Kehadiranmu',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kehadiran kamu bulan ini sangat baik. Pertahankan ya!',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.55),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _miniBadge(AppColors.success, '92 Hadir'),
                    _miniBadge(AppColors.warning, '5 Telat'),
                    _miniBadge(AppColors.info, '2 Izin'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniBadge(Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
