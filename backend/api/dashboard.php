<?php
/**
 * Attendify API - GET /api/dashboard.php
 *
 * Params   : role (admin|guru|siswa), student_id (wajib jika role=siswa)
 * Response : statistik sesuai role.
 *            - admin/guru: today counts, attendanceRate, totalStudents, weeklyTrend
 *            - siswa     : todayRecord, monthlyRecap, attendanceRate
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../models/Attendance.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    respond_error('Method tidak diizinkan. Gunakan GET.', 405);
}

$role      = query_param('role', 'admin');
$studentId = query_param('student_id');

if (!in_array($role, ['admin', 'guru', 'siswa'], true)) {
    respond_error("Parameter role tidak valid", 422, [
        'role' => "Nilai harus salah satu dari: admin, guru, siswa",
    ]);
}

if ($role === 'siswa') {
    if ($studentId === null || !ctype_digit($studentId)) {
        respond_error('Parameter student_id wajib berupa angka untuk role siswa', 422);
    }
    $stats = Attendance::studentStats((int) $studentId);
    respond($stats, 200, 'Statistik siswa');
}

respond(Attendance::dashboardStats(), 200, 'Statistik dashboard');
