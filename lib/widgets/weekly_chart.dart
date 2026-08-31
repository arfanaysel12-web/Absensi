import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/attendance_record.dart';
import '../providers/attendance_provider.dart';
import '../theme/app_colors.dart';

class WeeklyChart extends StatelessWidget {
  final AttendanceProvider provider;

  const WeeklyChart({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final breakdown = provider.weeklyBreakdown();
    final days = breakdown.keys.toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tren Kehadiran Mingguan',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.blue600.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '7 Hari',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.cyan400 : AppColors.blue600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 190,
            width: double.infinity,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _maxCount(breakdown) + 2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => isDark ? AppColors.navy700 : AppColors.navy900,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.round()} siswa',
                        const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final day = days[value.toInt()];
                        final label = DateFormat('E', 'id_ID').format(day);
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            label.substring(0, 3),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: (isDark ? Colors.white : AppColors.navy900).withValues(alpha: 0.05),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(days.length, (i) {
                  final records = breakdown[days[i]] ?? [];
                  final hadir = provider.countByStatus(records, AttendanceStatus.hadir);
                  final terlambat = provider.countByStatus(records, AttendanceStatus.terlambat);
                  final lainnya = records.length - hadir - terlambat;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: (hadir + terlambat + lainnya).toDouble(),
                        width: 16,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        rodStackItems: [
                          BarChartRodStackItem(0, hadir.toDouble(), AppColors.success.withValues(alpha: 0.85)),
                          BarChartRodStackItem(hadir.toDouble(), (hadir + terlambat).toDouble(), AppColors.warning.withValues(alpha: 0.85)),
                          BarChartRodStackItem((hadir + terlambat).toDouble(), (hadir + terlambat + lainnya).toDouble(), AppColors.danger.withValues(alpha: 0.75)),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(AppColors.success, 'Hadir'),
              const SizedBox(width: 14),
              _legendDot(AppColors.warning, 'Terlambat'),
              const SizedBox(width: 14),
              _legendDot(AppColors.danger, 'Izin/Alfa'),
            ],
          ),
        ],
      ),
    );
  }

  int _maxCount(Map<DateTime, List<AttendanceRecord>> map) {
    var max = 0;
    for (final list in map.values) {
      if (list.length > max) max = list.length;
    }
    return max;
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
