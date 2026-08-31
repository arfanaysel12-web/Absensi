import 'dart:async';

import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';
import '../services/api_service.dart';
import '../services/dummy_data_service.dart';

class AttendanceProvider extends ChangeNotifier {
  List<Student> _students = List.from(DummyDataService.students);
  List<AttendanceRecord> _records = DummyDataService.generateRecords();

  String _searchQuery = '';
  String _classFilter = 'Semua Kelas';
  bool _syncedFromApi = false;

  List<Student> get students => _students;
  List<AttendanceRecord> get records => _records;
  List<String> get classNames => DummyDataService.classNames;

  String get searchQuery => _searchQuery;
  String get classFilter => _classFilter;

  /// True bila data berasal dari REST API (backend aktif).
  bool get isSyncedFromApi => _syncedFromApi;

  List<Student> get filteredStudents {
    return _students.where((s) {
      final matchClass = _classFilter == 'Semua Kelas' || s.className == _classFilter;
      final q = _searchQuery.toLowerCase();
      final matchSearch = q.isEmpty ||
          s.name.toLowerCase().contains(q) ||
          s.nis.contains(q) ||
          s.className.toLowerCase().contains(q);
      return matchClass && matchSearch;
    }).toList();
  }

  AttendanceRecord? todayRecordOf(String studentId) {
    final now = DateTime.now();
    try {
      return _records.firstWhere(
        (r) =>
            r.studentId == studentId &&
            r.date.year == now.year &&
            r.date.month == now.month &&
            r.date.day == now.day,
      );
    } catch (_) {
      return null;
    }
  }

  Student? studentById(String id) {
    try {
      return _students.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setClassFilter(String value) {
    _classFilter = value;
    notifyListeners();
  }

  int countByStatus(List<AttendanceRecord> source, AttendanceStatus status) =>
      source.where((r) => r.status == status).length;

  List<AttendanceRecord> recordsOn(DateTime date) {
    return _records
        .where((r) =>
            r.date.year == date.year && r.date.month == date.month && r.date.day == date.day)
        .toList();
  }

  Map<DateTime, List<AttendanceRecord>> weeklyBreakdown() {
    final now = DateTime.now();
    final map = <DateTime, List<AttendanceRecord>>{};
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      map[day] = recordsOn(day);
    }
    return map;
  }

  List<AttendanceRecord> recentRecords({int limit = 8}) {
    final sorted = List<AttendanceRecord>.from(_records)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }

  List<AttendanceRecord> recordsOfStudent(String studentId) {
    final list =
        _records.where((r) => r.studentId == studentId).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double attendanceRateToday() {
    final today = recordsOn(DateTime.now());
    if (today.isEmpty) return 0;
    final present =
        today.where((r) => r.status == AttendanceStatus.hadir || r.status == AttendanceStatus.terlambat).length;
    return present / today.length;
  }

  void addStudent(Student student) {
    _students = [student, ..._students];
    notifyListeners();
  }

  void registerFace(String studentId) {
    _students = [
      for (final s in _students)
        if (s.id == studentId) s.copyWith(faceRegistered: true) else s
    ];
    notifyListeners();
  }

  /// Ambil data siswa + riwayat absensi dari REST API.
  /// Bila backend tidak aktif, data dummy Tahap 1 tetap dipakai.
  Future<void> syncFromApi() async {
    try {
      final apiStudents = await ApiService.getStudents();
      final apiRecords = await ApiService.getHistory(limit: 500);
      _students = apiStudents;
      _records = apiRecords;
      _syncedFromApi = true;
      notifyListeners();
    } on ApiException {
      _syncedFromApi = false;
    } catch (_) {
      _syncedFromApi = false;
    }
  }

  void simulateScan({
    required String studentId,
    required AttendanceMethod method,
  }) {
    final student = studentById(studentId);
    if (student == null) return;
    final now = DateTime.now();
    final existing = todayRecordOf(studentId);

    if (existing != null && (existing.status == AttendanceStatus.hadir || existing.status == AttendanceStatus.terlambat)) {
      return;
    }

    late final AttendanceStatus status;
    late final DateTime checkIn;
    if (now.hour > 7 || (now.hour == 7 && now.minute > 30)) {
      status = AttendanceStatus.terlambat;
      checkIn = now;
    } else {
      status = AttendanceStatus.hadir;
      checkIn = now;
    }

    final record = AttendanceRecord(
      id: 'r${now.millisecondsSinceEpoch}',
      studentId: student.id,
      studentName: student.name,
      className: student.className,
      date: DateTime(now.year, now.month, now.day),
      checkIn: checkIn,
      status: existing?.status == AttendanceStatus.izin ? AttendanceStatus.izin : status,
      method: method,
    );

    _records = [
      ..._records.where((r) => r != existing),
      record,
    ];
    notifyListeners();

    // Kirim ke REST API bila backend aktif dan id numerik dari server.
    final apiId = int.tryParse(studentId);
    if (_syncedFromApi && apiId != null) {
      unawaited(
        ApiService.checkIn(studentId: apiId, method: method).then((_) {
          return syncFromApi();
        }).catchError((_) {}),
      );
    }
  }
}
