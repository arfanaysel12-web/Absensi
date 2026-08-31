<?php
/**
 * Attendify API - /api/attendance.php
 *
 * POST : check-in siswa. Body JSON:
 *        { "student_id": int } ATAU { "card_code": string },
 *        { "method": "qr"|"face"|"manual" (default qr) }
 *
 * GET  : absensi satu tanggal. Params: date (default hari ini), class, limit.
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../models/Student.php';
require_once __DIR__ . '/../models/Attendance.php';

$pdo    = Database::connection();
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

// ============================================================ POST (check-in)
if ($method === 'POST') {
    $body   = json_body();
    $errors = validate($body, [
        'method' => [['enum', ['qr', 'face', 'manual']]],
    ]);
    if ($errors !== []) {
        respond_error('Validasi gagal', 422, $errors);
    }

    $methodAbsen = clean_str($body['method'] ?? 'qr', 10);
    if ($methodAbsen === '') {
        $methodAbsen = 'qr';
    }

    // Identifikasi siswa via student_id atau card_code
    if (!empty($body['student_id'])) {
        if (!ctype_digit((string) $body['student_id'])) {
            respond_error('student_id harus angka', 422);
        }
        $stmtS = $pdo->prepare(
            'SELECT s.id, s.nis, s.name, c.name AS class_name
             FROM students s JOIN classes c ON c.id = s.class_id
             WHERE s.id = :id LIMIT 1'
        );
        $stmtS->execute(['id' => (int) $body['student_id']]);
    } elseif (!empty($body['card_code'])) {
        $code = clean_str($body['card_code'], 64);
        $stmtS = $pdo->prepare(
            'SELECT s.id, s.nis, s.name, c.name AS class_name
             FROM student_cards sc
             JOIN students s ON s.id = sc.student_id
             JOIN classes  c ON c.id = s.class_id
             WHERE sc.card_code = :code LIMIT 1'
        );
        $stmtS->execute(['code' => $code]);
    } else {
        respond_error('student_id atau card_code wajib dikirim', 422);
    }

    $student = $stmtS->fetch();
    if (!$student) {
        respond_error('Siswa tidak ditemukan', 404);
    }

    [$ok, $code2, $payload] = Attendance::processCheckIn($student, $methodAbsen);

    if (!$ok) {
        respond($payload, $code2, $payload['detail'] ?? 'Check-in gagal');
    }

    respond($payload, 201, 'Absensi berhasil (' . $payload['status'] . ')');
}

// ============================================================ GET
if ($method === 'GET') {
    $date = query_param('date', date('Y-m-d'));

    $dt = DateTime::createFromFormat('Y-m-d', $date);
    if (!$dt || $dt->format('Y-m-d') !== $date) {
        respond_error('Format tanggal harus Y-m-d', 422);
    }

    $records = Attendance::recordsOnDate($date, (int) (query_param('limit') ?? 20));

    respond([
        'date'    => $date,
        'count'   => count($records),
        'records' => $records,
    ], 200, 'Data absensi');
}

respond_error('Method tidak diizinkan. Gunakan GET atau POST.', 405);
