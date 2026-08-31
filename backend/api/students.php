<?php
/**
 * Attendify API - /api/students.php
 *
 * GET  : daftar siswa. Params: search, class, limit
 * POST : tambah siswa. Body JSON:
 *        { nis, name, class_id | className, gender, phone?, address? }
 *        Otomatis membuat kartu pelajar (ATD-{nis}).
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../models/Student.php';

$pdo = Database::connection();
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

// ============================================================ GET
if ($method === 'GET') {
    $students = Student::all(
        query_param('search'),
        query_param('class'),
        (int) (query_param('limit') ?? 200)
    );

    respond([
        'count'    => count($students),
        'students' => $students,
    ], 200, 'Daftar siswa');
}

// ============================================================ POST
if ($method === 'POST') {
    $body   = json_body();
    $errors = require_fields($body, ['nis', 'name', 'gender']);
    $errors += validate($body, [
        'nis'    => [['max', 20]],
        'name'   => [['min', 3], ['max', 100]],
        'gender' => [['enum', ['Laki-laki', 'Perempuan']]],
        'phone'  => [['max', 20]],
    ]);
    if ($errors !== []) {
        respond_error('Validasi gagal', 422, $errors);
    }

    $nis      = clean_str($body['nis'], 20);
    $name     = clean_str($body['name'], 100);
    $gender   = clean_str($body['gender'], 10);
    $phone    = clean_str($body['phone'] ?? '', 20);
    $address  = clean_str($body['address'] ?? '', 500);

    // NIS unik
    if (Student::findByNis($nis) !== null) {
        respond_error('NIS sudah terdaftar', 409, ['nis' => 'NIS sudah digunakan siswa lain']);
    }

    // Resolusi kelas (id langsung atau nama kelas)
    if (!empty($body['class_id'])) {
        $classId = (int) $body['class_id'];
        $stmtC   = $pdo->prepare('SELECT id FROM classes WHERE id = :id LIMIT 1');
        $stmtC->execute(['id' => $classId]);
    } elseif (!empty($body['className'])) {
        $stmtC = $pdo->prepare('SELECT id FROM classes WHERE name = :name LIMIT 1');
        $stmtC->execute(['name' => clean_str($body['className'], 50)]);
    } else {
        respond_error('Validasi gagal', 422, ['class_id' => 'class_id atau className wajib diisi']);
    }

    $classRow = $stmtC->fetch();
    if (!$classRow) {
        respond_error('Kelas tidak ditemukan', 422, ['class_id' => 'Kelas tidak valid']);
    }
    $classId = (int) $classRow['id'];

    // ---- Transaksi: buat siswa + kartu pelajar ----
    try {
        $pdo->beginTransaction();

        $studentId = Student::create([
            'nis'      => $nis,
            'name'     => $name,
            'class_id' => $classId,
            'gender'   => $gender,
            'phone'    => $phone,
            'address'  => $address,
        ]);

        $cardCode = 'ATD-' . $nis;
        $stmtCard = $pdo->prepare(
            'INSERT INTO student_cards (student_id, card_code, status)
             VALUES (:sid, :code, :status)'
        );
        $stmtCard->execute([
            'sid'    => $studentId,
            'code'   => $cardCode,
            'status' => 'aktif',
        ]);

        $pdo->commit();
    } catch (PDOException $e) {
        $pdo->rollBack();
        respond_error('Gagal menyimpan data siswa', 500,
            APP_DEBUG ? ['detail' => $e->getMessage()] : null);
    }

    respond(['student' => Student::find($studentId)], 201, 'Siswa berhasil ditambahkan');
}

respond_error('Method tidak diizinkan. Gunakan GET atau POST.', 405);
