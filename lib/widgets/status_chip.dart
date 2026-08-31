import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../theme/app_colors.dart';

class StatusChip extends StatelessWidget {
  final AttendanceStatus status;
  final bool filled;

  const StatusChip({super.key, required this.status, this.filled = true});

  Color get _color {
    switch (status) {
      case AttendanceStatus.hadir:
        return AppColors.success;
      case AttendanceStatus.terlambat:
        return AppColors.warning;
      case AttendanceStatus.izin:
        return AppColors.info;
      case AttendanceStatus.alfa:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? _color.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _color.withValues(alpha: filled ? 0 : 0.4)),
      ),
      child: Text(
        AttendanceRecord.labelOf(status),
        style: TextStyle(
          color: _color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
