<?php
/**
 * Attendify API - GET /api/history.php
 *
 * Params (semua opsional):
 *   student_id, status (hadir|terlambat|izin|alfa), class,
 *   date_from, date_to, limit (default 100, max 500)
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

// ---- Validasi filter ----
$errors = [];

$status = query_param('status');
if ($status !== null && !in_array($status, ['hadir', 'terlambat', 'izin', 'alfa'], true)) {
    $errors['status'] = 'Status harus: hadir, terlambat, izin, atau alfa';
}

foreach (['date_from' => query_param('date_from'), 'date_to' => query_param('date_to')] as $key => $value) {
    if ($value !== null) {
        $dt = DateTime::createFromFormat('Y-m-d', $value);
        if (!$dt || $dt->format('Y-m-d') !== $value) {
            $errors[$key] = 'Format tanggal harus Y-m-d';
        }
    }
}

$studentId = query_param('student_id');
if ($studentId !== null && !ctype_digit($studentId)) {
    $errors['student_id'] = 'student_id harus angka';
}

$limit = query_param('limit');
if ($limit !== null && !ctype_digit($limit)) {
    $errors['limit'] = 'limit harus angka';
}

if ($errors !== []) {
    respond_error('Validasi gagal', 422, $errors);
}

$records = Attendance::history([
    'student_id' => $studentId,
    'status'     => $status,
    'class'      => query_param('class'),
    'date_from'  => query_param('date_from'),
    'date_to'    => query_param('date_to'),
    'limit'      => (int) ($limit ?? 100),
]);

respond([
    'count'   => count($records),
    'filters' => [
        'studentId' => $studentId !== null ? (int) $studentId : null,
        'status'    => $status,
        'class'     => query_param('class'),
        'dateFrom'  => query_param('date_from'),
        'dateTo'    => query_param('date_to'),
    ],
    'records' => $records,
], 200, 'Riwayat absensi');
