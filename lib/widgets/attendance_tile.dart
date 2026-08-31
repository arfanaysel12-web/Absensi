import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/attendance_record.dart';
import '../theme/app_colors.dart';
import 'gradient_avatar.dart';
import 'status_chip.dart';

class AttendanceTile extends StatelessWidget {
  final AttendanceRecord record;
  final bool showDate;

  const AttendanceTile({super.key, required this.record, this.showDate = false});

  IconData get _methodIcon {
    switch (record.method) {
      case AttendanceMethod.qr:
        return Icons.qr_code_scanner_rounded;
      case AttendanceMethod.face:
        return Icons.face_retouching_natural_rounded;
      case AttendanceMethod.manual:
        return Icons.edit_note_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateLabel = DateFormat('d MMM', 'id_ID').format(record.date);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : AppColors.navy900).withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          GradientAvatar(initials: record.studentName.isNotEmpty ? _initials() : '-', size: 40, fontSize: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.studentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(_methodIcon, size: 13, color: AppColors.cyan500),
                    const SizedBox(width: 4),
                    Text(
                      showDate ? '$dateLabel • ${record.timeLabel}' : record.timeLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• ${record.className}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          StatusChip(status: record.status),
        ],
      ),
    );
  }

  String _initials() {
    final parts = record.studentName.split(' ');
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'.toUpperCase();
  }
}
