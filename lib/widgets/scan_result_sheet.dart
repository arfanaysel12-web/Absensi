import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../theme/app_colors.dart';
import 'gradient_avatar.dart';
import 'status_chip.dart';

enum ScanResultType { success, alreadyCheckedIn, error }

class ScanResultSheet {
  ScanResultSheet._();

  static Future<T?> show<T>(
    BuildContext context, {
    required ScanResultType type,
    required IconData icon,
    required Color color,
    required String title,
    String? name,
    String? nis,
    String? className,
    String? time,
    AttendanceStatus? status,
    String? detail,
    String methodLabel = 'Scan Kartu',
    IconData methodIcon = Icons.qr_code_scanner_rounded,
    String actionLabel = 'Tutup',
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: type != ScanResultType.success ? true : false,
      enableDrag: type != ScanResultType.success ? true : false,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;

        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 550),
                curve: Curves.elasticOut,
                builder: (context, value, child) =>
                    Transform.scale(scale: value.clamp(0, 1), child: child),
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 40),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800),
              ),
              if (detail != null && detail.isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: Theme.of(sheetContext)
                        .textTheme
                        .bodySmall
                        ?.color
                        ?.withValues(alpha: 0.55),
                  ),
                ),
              ],
              if (type == ScanResultType.success && name != null) ...[
                const SizedBox(height: 18),
                GradientAvatar(initials: _initialsOf(name), size: 74, fontSize: 24),
                const SizedBox(height: 11),
                Text(
                  name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  nis != null && className != null
                      ? 'NIS $nis  •  $className'
                      : (nis ?? className ?? ''),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(sheetContext)
                        .textTheme
                        .bodySmall
                        ?.color
                        ?.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _badge(
                      Icons.schedule_rounded,
                      time ?? '-',
                      AppColors.blue600,
                    ),
                    const SizedBox(width: 8),
                    if (status != null) ...[
                      StatusChip(status: status),
                      const SizedBox(width: 8),
                    ],
                    _badge(
                      methodIcon,
                      methodLabel,
                      AppColors.cyan600,
                    ),
                  ],
                ),
              ] else if (name != null && name.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (time != null && time != '-')
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: type == ScanResultType.error
                      ? AppColors.blue600
                      : (type == ScanResultType.alreadyCheckedIn
                          ? AppColors.warning
                          : AppColors.success),
                ),
                child: Text(actionLabel),
              ),
            ],
          ),
        );
      },
    );
  }

  static Future<T?> showSuccess<T>(
    BuildContext context, {
    required String name,
    String? nis,
    String? className,
    required String time,
    required AttendanceStatus status,
    String methodLabel = 'Scan Kartu',
    IconData methodIcon = Icons.qr_code_scanner_rounded,
  }) {
    return show(
      context,
      type: ScanResultType.success,
      icon: Icons.check_circle_rounded,
      color: AppColors.success,
      title: 'Absensi Berhasil!',
      name: name,
      nis: nis,
      className: className,
      time: time,
      status: status,
      methodLabel: methodLabel,
      methodIcon: methodIcon,
      actionLabel: 'Selesai',
    );
  }

  static Future<T?> showAlreadyCheckedIn<T>(
    BuildContext context, {
    required String title,
    required String name,
    required String time,
    String? detail,
  }) {
    return show(
      context,
      type: ScanResultType.alreadyCheckedIn,
      icon: Icons.warning_amber_rounded,
      color: AppColors.warning,
      title: title,
      name: name,
      time: time,
      detail: detail,
      actionLabel: 'Mengerti',
    );
  }

  static Future<T?> showError<T>(
    BuildContext context, {
    required String title,
    required String detail,
    String actionLabel = 'Coba Lagi',
  }) {
    return show(
      context,
      type: ScanResultType.error,
      icon: Icons.cancel_rounded,
      color: AppColors.danger,
      title: title,
      detail: detail,
      actionLabel: actionLabel,
    );
  }

  static Widget _badge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }

  static String _initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'.toUpperCase();
  }
}
