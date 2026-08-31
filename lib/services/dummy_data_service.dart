import '../models/attendance_record.dart';
import '../models/student.dart';

class DummyDataService {
  DummyDataService._();

  static const List<Student> students = [
    Student(id: 's01', nis: '2210001', name: 'Arfan Aysel', className: 'XI RPL 1', gender: 'Laki-laki', phone: '0812-3456-7801', address: 'Jl. Merdeka No. 12, Bandung', faceRegistered: true, attendanceRate: 0.96),
    Student(id: 's02', nis: '2210002', name: 'Bunga Cahyani', className: 'XI RPL 1', gender: 'Perempuan', phone: '0812-3456-7802', address: 'Jl. Sukajadi No. 45, Bandung', faceRegistered: true, attendanceRate: 0.92),
    Student(id: 's03', nis: '2210003', name: 'Candra Wijaya', className: 'XI RPL 1', gender: 'Laki-laki', phone: '0812-3456-7803', address: 'Jl. Cihampelas No. 8, Bandung', faceRegistered: false, attendanceRate: 0.88),
    Student(id: 's04', nis: '2210004', name: 'Dewi Lestari', className: 'XI RPL 1', gender: 'Perempuan', phone: '0812-3456-7804', address: 'Jl. Setiabudi No. 210, Bandung', faceRegistered: true, attendanceRate: 0.99),
    Student(id: 's05', nis: '2210005', name: 'Eko Prasetyo', className: 'XI RPL 1', gender: 'Laki-laki', phone: '0812-3456-7805', address: 'Jl. Dipatiukur No. 67, Bandung', faceRegistered: false, attendanceRate: 0.81),
    Student(id: 's06', nis: '2210006', name: 'Fitri Handayani', className: 'XI RPL 2', gender: 'Perempuan', phone: '0812-3456-7806', address: 'Jl. Dago No. 33, Bandung', faceRegistered: true, attendanceRate: 0.95),
    Student(id: 's07', nis: '2210007', name: 'Gilang Ramadhan', className: 'XI RPL 2', gender: 'Laki-laki', phone: '0812-3456-7807', address: 'Jl. Pasteur No. 90, Bandung', faceRegistered: false, attendanceRate: 0.76),
    Student(id: 's08', nis: '2210008', name: 'Hana Salsabila', className: 'XI RPL 2', gender: 'Perempuan', phone: '0812-3456-7808', address: 'Jl. Riau No. 21, Bandung', faceRegistered: true, attendanceRate: 0.97),
    Student(id: 's09', nis: '2210009', name: 'Indra Kusuma', className: 'X RPL 1', gender: 'Laki-laki', phone: '0812-3456-7809', address: 'Jl. Ashari No. 5, Bandung', faceRegistered: false, attendanceRate: 0.84),
    Student(id: 's10', nis: '2210010', name: 'Jihan Aulia', className: 'X RPL 1', gender: 'Perempuan', phone: '0812-3456-7810', address: 'Jl. Sumur Bandung No. 14, Bandung', faceRegistered: true, attendanceRate: 0.93),
    Student(id: 's11', nis: '2210011', name: 'Kevin Ardiansyah', className: 'X RPL 1', gender: 'Laki-laki', phone: '0812-3456-7811', address: 'Jl. Gardujati No. 77, Bandung', faceRegistered: false, attendanceRate: 0.72),
    Student(id: 's12', nis: '2210012', name: 'Laila Nur Azizah', className: 'X RPL 2', gender: 'Perempuan', phone: '0812-3456-7812', address: 'Jl. Cikutra No. 102, Bandung', faceRegistered: true, attendanceRate: 0.98),
    Student(id: 's13', nis: '2210013', name: 'Maulana Yusuf', className: 'X RPL 2', gender: 'Laki-laki', phone: '0812-3456-7813', address: 'Jl. Antapani No. 56, Bandung', faceRegistered: false, attendanceRate: 0.86),
    Student(id: 's14', nis: '2210014', name: 'Nadia Puspita', className: 'X RPL 2', gender: 'Perempuan', phone: '0812-3456-7814', address: 'Jl. Kopo No. 188, Bandung', faceRegistered: true, attendanceRate: 0.91),
    Student(id: 's15', nis: '2210015', name: 'Oktavianus Sitorus', className: 'X RPL 2', gender: 'Laki-laki', phone: '0812-3456-7815', address: 'Jl. Soekarno Hatta No. 300, Bandung', faceRegistered: false, attendanceRate: 0.79),
  ];

  static const List<String> classNames = ['Semua Kelas', 'X RPL 1', 'X RPL 2', 'XI RPL 1', 'XI RPL 2'];

  static List<AttendanceRecord> generateRecords() {
    final now = DateTime.now();
    final records = <AttendanceRecord>[];
    var counter = 0;

    final schedule = <String, List<(AttendanceStatus, AttendanceMethod, int)>>{
      's01': [(AttendanceStatus.hadir, AttendanceMethod.face, 6), (AttendanceStatus.hadir, AttendanceMethod.qr, 43), (AttendanceStatus.hadir, AttendanceMethod.face, 41), (AttendanceStatus.terlambat, AttendanceMethod.qr, 22), (AttendanceStatus.hadir, AttendanceMethod.face, 40), (AttendanceStatus.hadir, AttendanceMethod.qr, 38), (AttendanceStatus.hadir, AttendanceMethod.face, 39)],
      's02': [(AttendanceStatus.hadir, AttendanceMethod.qr, 44), (AttendanceStatus.izin, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 47), (AttendanceStatus.hadir, AttendanceMethod.face, 42), (AttendanceStatus.hadir, AttendanceMethod.qr, 45), (AttendanceStatus.hadir, AttendanceMethod.face, 37), (AttendanceStatus.hadir, AttendanceMethod.qr, 46)],
      's03': [(AttendanceStatus.hadir, AttendanceMethod.qr, 51), (AttendanceStatus.hadir, AttendanceMethod.qr, 49), (AttendanceStatus.alfa, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 48), (AttendanceStatus.terlambat, AttendanceMethod.qr, 31), (AttendanceStatus.hadir, AttendanceMethod.face, 52), (AttendanceStatus.hadir, AttendanceMethod.qr, 50)],
      's04': [(AttendanceStatus.hadir, AttendanceMethod.face, 36), (AttendanceStatus.hadir, AttendanceMethod.face, 34), (AttendanceStatus.hadir, AttendanceMethod.qr, 35), (AttendanceStatus.hadir, AttendanceMethod.face, 33), (AttendanceStatus.hadir, AttendanceMethod.qr, 32), (AttendanceStatus.hadir, AttendanceMethod.face, 30), (AttendanceStatus.hadir, AttendanceMethod.face, 29)],
      's05': [(AttendanceStatus.terlambat, AttendanceMethod.qr, 58), (AttendanceStatus.hadir, AttendanceMethod.qr, 55), (AttendanceStatus.izin, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 54), (AttendanceStatus.alfa, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 53), (AttendanceStatus.terlambat, AttendanceMethod.face, 62)],
      's06': [(AttendanceStatus.hadir, AttendanceMethod.face, 40), (AttendanceStatus.hadir, AttendanceMethod.qr, 44), (AttendanceStatus.hadir, AttendanceMethod.face, 39), (AttendanceStatus.hadir, AttendanceMethod.qr, 41), (AttendanceStatus.hadir, AttendanceMethod.face, 43), (AttendanceStatus.hadir, AttendanceMethod.qr, 38), (AttendanceStatus.hadir, AttendanceMethod.face, 42)],
      's07': [(AttendanceStatus.alfa, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 57), (AttendanceStatus.terlambat, AttendanceMethod.qr, 65), (AttendanceStatus.hadir, AttendanceMethod.qr, 59), (AttendanceStatus.hadir, AttendanceMethod.qr, 61), (AttendanceStatus.terlambat, AttendanceMethod.qr, 66), (AttendanceStatus.alfa, AttendanceMethod.manual, 0)],
      's08': [(AttendanceStatus.hadir, AttendanceMethod.face, 37), (AttendanceStatus.hadir, AttendanceMethod.qr, 35), (AttendanceStatus.hadir, AttendanceMethod.face, 34), (AttendanceStatus.hadir, AttendanceMethod.qr, 38), (AttendanceStatus.hadir, AttendanceMethod.qr, 36), (AttendanceStatus.hadir, AttendanceMethod.face, 33), (AttendanceStatus.hadir, AttendanceMethod.face, 31)],
      's09': [(AttendanceStatus.hadir, AttendanceMethod.qr, 50), (AttendanceStatus.terlambat, AttendanceMethod.qr, 60), (AttendanceStatus.hadir, AttendanceMethod.qr, 52), (AttendanceStatus.izin, AttendanceMethod.manual, 0), (AttendanceStatus.hadir, AttendanceMethod.qr, 49), (AttendanceStatus.hadir, AttendanceMethod.face, 53), (AttendanceStatus.terlambat, AttendanceMethod.qr, 64)],
      's10': [(AttendanceStatus.hadir, AttendanceMethod.face, 38), (AttendanceStatus.hadir, AttendanceMethod.qr, 42), (AttendanceStatus.hadir, AttendanceMethod.face, 40), (AttendanceStatus.hadir, AttendanceMethod.qr, 39), (AttendanceStatus.hadir, AttendanceMethod.face, 44), (AttendanceStatus.hadir, AttendanceMethod.qr, 37), (AttendanceStatus.hadir, AttendanceMethod.face, 45)],
    };

    final fallbackStudents = ['s11', 's12', 's13', 's14', 's15'];
    final fallbackPatterns = [
      [AttendanceStatus.hadir, AttendanceStatus.terlambat, AttendanceStatus.hadir, AttendanceStatus.alfa, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.izin],
      [AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.izin, AttendanceStatus.hadir, AttendanceStatus.hadir],
      [AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.terlambat, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.alfa, AttendanceStatus.hadir],
      [AttendanceStatus.izin, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir, AttendanceStatus.hadir],
      [AttendanceStatus.hadir, AttendanceStatus.alfa, AttendanceStatus.hadir, AttendanceStatus.terlambat, AttendanceStatus.hadir, AttendanceStatus.terlambat, AttendanceStatus.hadir],
    ];

    for (var dayOffset = 6; dayOffset >= 0; dayOffset--) {
      final date = DateTime(now.year, now.month, now.day - dayOffset);
      if (date.weekday == DateTime.sunday) continue;

      for (final entry in schedule.entries) {
        final student = students.firstWhere((s) => s.id == entry.key);
        final idx = 6 - dayOffset;
        if (idx >= entry.value.length) continue;
        final (status, method, minute) = entry.value[idx];
        if (status == AttendanceStatus.izin && method == AttendanceMethod.manual && minute == 0) {
          records.add(AttendanceRecord(
            id: 'r${counter++}',
            studentId: student.id,
            studentName: student.name,
            className: student.className,
            date: date,
            status: status,
            method: method,
          ));
          continue;
        }
        if (status == AttendanceStatus.alfa) {
          records.add(AttendanceRecord(
            id: 'r${counter++}',
            studentId: student.id,
            studentName: student.name,
            className: student.className,
            date: date,
            status: status,
            method: AttendanceMethod.manual,
          ));
          continue;
        }
        records.add(AttendanceRecord(
          id: 'r${counter++}',
          studentId: student.id,
          studentName: student.name,
          className: student.className,
          date: date,
          checkIn: DateTime(date.year, date.month, date.day, 7, minute),
          status: status,
          method: method,
        ));
      }

      for (var i = 0; i < fallbackStudents.length; i++) {
        final student = students.firstWhere((s) => s.id == fallbackStudents[i]);
        final idx = 6 - dayOffset;
        if (idx >= fallbackPatterns[i].length) continue;
        final status = fallbackPatterns[i][idx];
        if (status == AttendanceStatus.izin || status == AttendanceStatus.alfa) {
          records.add(AttendanceRecord(
            id: 'r${counter++}',
            studentId: student.id,
            studentName: student.name,
            className: student.className,
            date: date,
            status: status,
            method: AttendanceMethod.manual,
          ));
        } else {
          final minute = status == AttendanceStatus.terlambat ? 20 + i * 3 : 30 + i * 2;
          records.add(AttendanceRecord(
            id: 'r${counter++}',
            studentId: student.id,
            studentName: student.name,
            className: student.className,
            date: date,
            checkIn: DateTime(date.year, date.month, date.day, 7, minute),
            status: status,
            method: i.isEven ? AttendanceMethod.qr : AttendanceMethod.face,
          ));
        }
      }
    }

    return records;
  }
}


