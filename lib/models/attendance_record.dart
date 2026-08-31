enum AttendanceStatus { hadir, terlambat, izin, alfa }

enum AttendanceMethod { qr, face, manual }

class AttendanceRecord {
  final String id;
  final String studentId;
  final String studentName;
  final String className;
  final DateTime date;
  final DateTime? checkIn;
  final AttendanceStatus status;
  final AttendanceMethod method;

  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.date,
    this.checkIn,
    required this.status,
    required this.method,
  });

  String get timeLabel {
    if (checkIn == null) return '-';
    final h = checkIn!.hour.toString().padLeft(2, '0');
    final m = checkIn!.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String labelOf(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.hadir:
        return 'Hadir';
      case AttendanceStatus.terlambat:
        return 'Terlambat';
      case AttendanceStatus.izin:
        return 'Izin';
      case AttendanceStatus.alfa:
        return 'Alfa';
    }
  }

  static String methodLabel(AttendanceMethod method) {
    switch (method) {
      case AttendanceMethod.qr:
        return 'QR Card';
      case AttendanceMethod.face:
        return 'Face ID';
      case AttendanceMethod.manual:
        return 'Manual';
    }
  }
}
