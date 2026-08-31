import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/attendance_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  AttendanceStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();
    final auth = context.watch<AuthProvider>();

    final allRecords = auth.isStudent
        ? provider.recordsOfStudent(auth.user!.studentId!)
        : List<AttendanceRecord>.from(provider.records)..sort((a, b) => b.date.compareTo(a.date));

    final filtered =
        _filter == null ? allRecords : allRecords.where((r) => r.status == _filter).toList();

    final grouped = <DateTime, List<AttendanceRecord>>{};
    for (final record in filtered) {
      final key = DateTime(record.date.year, record.date.month, record.date.day);
      grouped.putIfAbsent(key, () => []).add(record);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
              child: Text('Riwayat Absensi', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 22)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Text(
                '${filtered.length} catatan ditemukan',
                style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5), fontWeight: FontWeight.w500),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  _filterChip(null, 'Semua'),
                  const SizedBox(width: 8),
                  for (final status in AttendanceStatus.values) ...[
                    _filterChip(status, AttendanceRecord.labelOf(status)),
                    if (status != AttendanceStatus.alfa) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: filtered.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        key: ValueKey(_filter),
                        color: AppColors.blue600,
                        onRefresh: () async => Future.delayed(const Duration(milliseconds: 500)),
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 130),
                          itemCount: sortedDays.length,
                          itemBuilder: (context, index) {
                            final day = sortedDays[index];
                            final dayRecords = grouped[day]!;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                                  child: Row(
                                    children: [
                                      Container(width: 4, height: 15, decoration: BoxDecoration(color: AppColors.blue600, borderRadius: BorderRadius.circular(3))),
                                      const SizedBox(width: 8),
                                      Text(_dayLabel(day), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                      const Spacer(),
                                      Text('${dayRecords.length} siswa', style: TextStyle(fontSize: 11.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45))),
                                    ],
                                  ),
                                ),
                                ...dayRecords.map((r) => Padding(
                                      padding: const EdgeInsets.only(bottom: 9),
                                      child: AttendanceTile(record: r),
                                    )),
                              ],
                            );
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.25)),
          const SizedBox(height: 14),
          Text('Tidak ada data', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6))),
          const SizedBox(height: 5),
          Text('Coba ubah filter status', style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45))),
        ],
      ),
    );
  }

  Widget _filterChip(AttendanceStatus? status, String label) {
    final selected = _filter == status;
    Color? chipColor;
    if (status == AttendanceStatus.hadir) chipColor = AppColors.success;
    if (status == AttendanceStatus.terlambat) chipColor = AppColors.warning;
    if (status == AttendanceStatus.izin) chipColor = AppColors.info;
    if (status == AttendanceStatus.alfa) chipColor = AppColors.danger;

    return GestureDetector(
      onTap: () => setState(() => _filter = status),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : (Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : AppColors.white),
          borderRadius: BorderRadius.circular(13),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.blue600.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
              : AppColors.softShadow(context).map((s) => BoxShadow(color: s.color.withValues(alpha: 0.05), blurRadius: s.blurRadius, offset: s.offset)).toList(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (chipColor != null && !selected) ...[
              Icon(Icons.circle, size: 7, color: chipColor),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? AppColors.white : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(day.year, day.month, day.day)).inDays;
    if (diff == 0) return 'Hari Ini';
    if (diff == 1) return 'Kemarin';
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(day);
  }
}
