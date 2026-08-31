import 'package:flutter/material.dart';

import '../models/student.dart';
import '../theme/app_colors.dart';
import 'gradient_avatar.dart';

class StudentTile extends StatelessWidget {
  final Student student;
  final VoidCallback onTap;

  const StudentTile({super.key, required this.student, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.softShadow(context),
        ),
        child: Row(
          children: [
            GradientAvatar(initials: student.initials, size: 46),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${student.className}  •  NIS ${student.nis}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${(student.attendanceRate * 100).round()}%',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _rateColor(student.attendanceRate),
                  ),
                ),
                const SizedBox(height: 3),
                Icon(
                  student.faceRegistered ? Icons.face_retouching_natural_rounded : Icons.face_retouching_off_rounded,
                  size: 15,
                  color: student.faceRegistered
                      ? AppColors.cyan500
                      : Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.3),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _rateColor(double rate) {
    if (rate >= 0.9) return AppColors.success;
    if (rate >= 0.8) return AppColors.warning;
    return AppColors.danger;
  }
}
