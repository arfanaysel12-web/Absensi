import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/attendance_record.dart';
import '../models/student.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  /// Payload `data` dari envelope respons bila tersedia (mis. detail 409).
  final Map<String, dynamic>? data;

  ApiException(this.message, this.statusCode, {this.data});

  @override
  String toString() => message;
}

/// Klien HTTP untuk REST API Attendify (backend PHP).
///
/// Menggunakan `package:http` agar kompatibel Web + Android.
/// Semua method melempar [ApiException] saat request gagal.
class ApiService {
  ApiService._();

  static final http.Client _client = http.Client();

  static Future<Map<String, dynamic>> _get(String path, [Map<String, String>? query]) async {
    return _request('GET', path, query: query);
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) {
    return _request(method, path, body: body);
  }

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/$path').replace(
        queryParameters: (query == null || query.isEmpty) ? null : query,
      );

      http.Response response;
      final headers = {'Content-Type': 'application/json'};

      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
        case 'POST':
          response = await _client.post(uri, headers: headers, body: body != null ? jsonEncode(body) : null);
        case 'PUT':
          response = await _client.put(uri, headers: headers, body: body != null ? jsonEncode(body) : null);
        case 'DELETE':
          response = await _client.delete(uri, headers: headers);
        default:
          response = await _client.get(uri, headers: headers);
      }

      final statusCode = response.statusCode;
      final responseBody = response.body;

      if (responseBody.isEmpty) {
        throw ApiException('Respons server kosong', statusCode);
      }

      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) {
        throw ApiException('Format respons tidak valid', statusCode);
      }

      // Envelope gagal -> lempar langsung beserta payload `data` (mis. 409).
      if (decoded['success'] == false) {
        throw ApiException(
          decoded['message'] as String? ?? 'Request gagal',
          statusCode,
          data:
              decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : null,
        );
      }

      return {'_status': statusCode, ...decoded};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Koneksi ke server timeout', -2);
    } on FormatException {
      throw ApiException('Respons server bukan JSON yang valid', -3);
    } catch (e) {
      // SocketException (native), ClientException (web), dll.
      final msg = e.toString().contains('SocketException')
          ? 'Tidak dapat terhubung ke server'
          : 'Kesalahan jaringan: $e';
      throw ApiException(msg, -1);
    }
  }

  // ================================================================
  // LOGIN
  // ================================================================

  /// POST /login.php -> AppUser bila sukses.
  static Future<AppUser> login(String email, String password) async {
    final res = await _send('POST', 'login.php', {
      'email': email,
      'password': password,
    });

    if ((res['success'] as bool? ?? false) && res['_status'] == 200) {
      final data = res['data'] as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>;
      return _mapUser(user);
    }

    throw ApiException(
      res['message'] as String? ?? 'Login gagal',
      res['_status'] as int,
    );
  }

  // ---- REGISTER ----
  static Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required UserRole role,
  }) async {
    final res = await _send('POST', 'register.php', {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'role': role == UserRole.siswa ? 'siswa' : 'guru',
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Pendaftaran gagal',
        res['_status'] as int,
      );
    }
  }

  // ================================================================
  // DASHBOARD
  // ================================================================

  /// GET /dashboard.php
  static Future<Map<String, dynamic>> dashboard({
    required String role,
    int? studentId,
  }) async {
    final res = await _get('dashboard.php', {
      'role': role,
      if (studentId != null) 'student_id': '$studentId',
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal memuat dashboard',
        res['_status'] as int,
      );
    }
    return res['data'] as Map<String, dynamic>;
  }

  // ================================================================
  // STUDENTS
  // ================================================================

  /// GET /students.php
  static Future<List<Student>> getStudents({
    String? search,
    String? className,
  }) async {
    final res = await _get('students.php', {
      if (search != null && search.isNotEmpty) 'search': search,
      if (className != null && className.isNotEmpty) 'class': className,
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal memuat siswa',
        res['_status'] as int,
      );
    }

    final list = (res['data']?['students'] as List?) ?? const [];
    return list.map((e) => _mapStudent(e as Map<String, dynamic>)).toList();
  }

  /// GET /student_detail.php?id=
  static Future<Map<String, dynamic>> getStudentDetail(int studentId) async {
    final res = await _get('student_detail.php', {'id': '$studentId'});

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Siswa tidak ditemukan',
        res['_status'] as int,
      );
    }
    return res['data'] as Map<String, dynamic>;
  }

  /// POST /students.php
  static Future<Student> createStudent({
    required String nis,
    required String name,
    required String className,
    required String gender,
    String phone = '',
    String address = '',
  }) async {
    final res = await _send('POST', 'students.php', {
      'nis': nis,
      'name': name,
      'className': className,
      'gender': gender,
      'phone': phone,
      'address': address,
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal menambah siswa',
        res['_status'] as int,
      );
    }
    return _mapStudent(res['data']['student'] as Map<String, dynamic>);
  }

  /// PUT /student_detail.php?id=
  static Future<void> updateStudent(
    int id, {
    String? name,
    String? className,
    String? gender,
    String? phone,
    String? address,
  }) async {
    final res = await _send('PUT', 'student_detail.php?id=$id', {
      'name': ?name,
      'className': ?className,
      'gender': ?gender,
      'phone': ?phone,
      'address': ?address,
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal mengupdate siswa',
        res['_status'] as int,
      );
    }
  }

  /// DELETE /student_detail.php?id=
  static Future<void> deleteStudent(int id) async {
    final res = await _send('DELETE', 'student_detail.php?id=$id');

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal menghapus siswa',
        res['_status'] as int,
      );
    }
  }

  // ================================================================
  // ATTENDANCE / HISTORY / SCAN
  // ================================================================

  /// POST /attendance.php — check-in via student_id atau card_code.
  static Future<Map<String, dynamic>> checkIn({
    int? studentId,
    String? cardCode,
    AttendanceMethod method = AttendanceMethod.qr,
  }) async {
    final res = await _send('POST', 'attendance.php', {
      'student_id': ?studentId,
      'card_code': ?cardCode,
      'method': switch (method) {
        AttendanceMethod.qr => 'qr',
        AttendanceMethod.face => 'face',
        AttendanceMethod.manual => 'manual',
      },
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Absensi gagal',
        res['_status'] as int,
      );
    }
    return res['data'] as Map<String, dynamic>;
  }

  /// POST /scan_card.php — scan QR kartu pelajar + auto check-in.
  static Future<Map<String, dynamic>> scanCard(String cardCode) async {
    final res = await _send('POST', 'scan_card.php', {'card_code': cardCode});

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Scan gagal',
        res['_status'] as int,
      );
    }
    return res['data'] as Map<String, dynamic>;
  }

  /// GET /history.php
  static Future<List<AttendanceRecord>> getHistory({
    int? studentId,
    AttendanceStatus? status,
    String? className,
    DateTime? dateFrom,
    DateTime? dateTo,
    int limit = 200,
  }) async {
    String? fmt(DateTime? d) => d == null
        ? null
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final res = await _get('history.php', {
      if (studentId != null) 'student_id': '$studentId',
      if (status != null)
        'status': switch (status) {
          AttendanceStatus.hadir => 'hadir',
          AttendanceStatus.terlambat => 'terlambat',
          AttendanceStatus.izin => 'izin',
          AttendanceStatus.alfa => 'alfa',
        },
      if (className != null && className.isNotEmpty) 'class': className,
      'date_from': ?fmt(dateFrom),
      'date_to': ?fmt(dateTo),
      'limit': '$limit',
    });

    if (!(res['success'] as bool? ?? false)) {
      throw ApiException(
        res['message'] as String? ?? 'Gagal memuat riwayat',
        res['_status'] as int,
      );
    }

    final list = (res['data']?['records'] as List?) ?? const [];
    return list.map((e) => _mapRecord(e as Map<String, dynamic>)).toList();
  }

  // ================================================================
  // MAPPERS (JSON API -> model lokal Tahap 1)
  // ================================================================

  static AppUser _mapUser(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: switch (json['role']) {
        'admin' => UserRole.admin,
        'siswa' => UserRole.siswa,
        _ => UserRole.guru,
      },
      studentId: json['studentId']?.toString(),
      avatarColorSeed: json['role'] as String? ?? 'user',
    );
  }

  static Student _mapStudent(Map<String, dynamic> json) {
    return Student(
      id: json['id'].toString(),
      nis: json['nis'] as String? ?? '',
      name: json['name'] as String? ?? '',
      className: json['className'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      faceRegistered: json['faceRegistered'] as bool? ?? false,
      attendanceRate:
          (json['attendanceRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  static AttendanceRecord _mapRecord(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'].toString(),
      studentId: json['studentId'].toString(),
      studentName: json['studentName'] as String? ?? '',
      className: json['className'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      checkIn: json['checkIn'] == null ? null : DateTime.tryParse(json['checkIn']),
      status: switch (json['status']) {
        'hadir' => AttendanceStatus.hadir,
        'terlambat' => AttendanceStatus.terlambat,
        'izin' => AttendanceStatus.izin,
        _ => AttendanceStatus.alfa,
      },
      method: switch (json['method']) {
        'qr' => AttendanceMethod.qr,
        'face' => AttendanceMethod.face,
        _ => AttendanceMethod.manual,
      },
    );
  }
}
