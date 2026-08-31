<?php
/**
 * Attendify API - POST /api/scan_card.php
 *
 * Body JSON : { "card_code": string }
 *
 * Alur:
 * 1. Cari kartu pelajar berdasarkan card_code
 * 2. Cek status kartu (hilang/nonaktif ditolak)
 * 3. Proses check-in (logika sama dengan attendance.php)
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../models/Attendance.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    respond_error('Method tidak diizinkan. Gunakan POST.', 405);
}

$body   = json_body();
$errors = require_fields($body, ['card_code']);
if ($errors !== []) {
    respond_error('Validasi gagal', 422, $errors);
}

// Hasil scan bisa berupa card_code (ATD-xxxx) maupun langsung NIS.
$scannedValue = clean_str($body['card_code'], 64);

// ---- 1. Cari kartu + siswa (card_code dulu, lalu fallback NIS) ----
$pdo    = Database::connection();
$stmtSC = $pdo->prepare(
    'SELECT sc.id AS card_id, sc.status AS card_status, s.id, s.nis, s.name,
            c.name AS class_name
     FROM student_cards sc
     JOIN students s ON s.id = sc.student_id
     JOIN classes  c ON c.id = s.class_id
     WHERE sc.card_code = :code
     LIMIT 1'
);
$stmtSC->execute(['code' => $scannedValue]);
$row = $stmtSC->fetch();

if (!$row) {
    // Fallback: nilai yang discan adalah NIS langsung.
    $stmtNis = $pdo->prepare(
        'SELECT sc.id AS card_id, sc.status AS card_status, s.id, s.nis, s.name,
                c.name AS class_name
         FROM students s
         LEFT JOIN student_cards sc ON sc.student_id = s.id
         JOIN classes c ON c.id = s.class_id
         WHERE s.nis = :nis
         LIMIT 1'
    );
    $stmtNis->execute(['nis' => $scannedValue]);
    $row = $stmtNis->fetch();
}

if (!$row) {
    respond_error('Kartu tidak ditemukan', 404, ['cardCode' => $scannedValue]);
}

// ---- 2. Cek status kartu ----
if (($row['card_status'] ?? '') === 'hilang') {
    respond_error('Kartu dilaporkan HILANG. Hubungi admin.', 403);
}
if (!empty($row['card_status']) && $row['card_status'] !== 'aktif') {
    respond_error('Kartu tidak aktif', 403);
}

// ---- 3. Proses check-in (method qr) ----
[$ok, $httpCode, $payload] = Attendance::processCheckIn($row, 'qr');

if (!$ok) {
    respond($payload, $httpCode, $payload['detail'] ?? 'Scan gagal diproses');
}

respond($payload, 200, 'Scan berhasil - selamat datang, ' . $row['name'] . '!');
