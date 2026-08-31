<?php
/**
 * Attendify API - /api/student_detail.php
 *
 * GET    ?id=            : detail siswa + rekap + riwayat terbaru
 * PUT    ?id=  (JSON)    : edit siswa (field opsional: nis, name, className/class_id,
 *                          gender, phone, address)
 * DELETE ?id=            : hapus siswa (attendance, kartu & face_data ikut terhapus
 *                          via ON DELETE CASCADE)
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

// ---- Pastikan id tersedia & valid untuk semua method ----
$idParam = query_param('id');
if ($idParam === null || !ctype_digit($idParam)) {
    respond_error('Parameter id wajib berupa angka', 422);
}
$id = (int) $idParam;

// ============================================================ GET
if ($method === 'GET') {
    $student = Student::find($id);
    if ($student === null) {
        respond_error('Siswa tidak ditemukan', 404);
    }

    $history = Attendance::history(['student_id' => $id, 'limit' => 15]);

    respond([
        'student'       => $student,
        'recap'         => Student::recap($id),
        'recentRecords' => $history,
    ], 200, 'Detail siswa');
}

// ============================================================ PUT
if ($method === 'PUT') {
    if (Student::find($id) === null) {
        respond_error('Siswa tidak ditemukan', 404);
    }

    $body   = json_body();
    $errors = validate($body, [
        'nis'    => [['max', 20]],
        'name'   => [['min', 3], ['max', 100]],
        'gender' => [['enum', ['Laki-laki', 'Perempuan']]],
        'phone'  => [['max', 20]],
    ]);
    if (isset($body['name']) && trim((string) $body['name']) === '') {
        $errors['name'] = "Field 'name' wajib diisi";
    }
    if ($errors !== []) {
        respond_error('Validasi gagal', 422, $errors);
    }

    $fields = [];

    if (isset($body['nis'])) {
        $nis   = clean_str($body['nis'], 20);
        $other = Student::findByNis($nis);
        if ($other !== null && (int) $other['id'] !== $id) {
            respond_error('NIS sudah digunakan siswa lain', 409, ['nis' => 'NIS duplikat']);
        }
        $fields['nis'] = $nis;
    }

    if (isset($body['name'])) {
        $fields['name'] = clean_str($body['name'], 100);
    }

    if (isset($body['gender'])) {
        $fields['gender'] = clean_str($body['gender'], 10);
    }

    if (isset($body['phone'])) {
        $fields['phone'] = clean_str($body['phone'], 20);
        $fields['phone'] = $fields['phone'] === '' ? null : $fields['phone'];
    }

    if (isset($body['address'])) {
        $fields['address'] = clean_str($body['address'], 500) ?: null;
    }

    // Resolusi kelas bila diubah
    if (!empty($body['class_id']) || !empty($body['className'])) {
        if (!empty($body['class_id'])) {
            $stmtC = $pdo->prepare('SELECT id FROM classes WHERE id = :id LIMIT 1');
            $stmtC->execute(['id' => (int) $body['class_id']]);
        } else {
            $stmtC = $pdo->prepare('SELECT id FROM classes WHERE name = :name LIMIT 1');
            $stmtC->execute(['name' => clean_str($body['className'], 50)]);
        }
        $classRow = $stmtC->fetch();
        if (!$classRow) {
            respond_error('Kelas tidak ditemukan', 422, ['class_id' => 'Kelas tidak valid']);
        }
        $fields['class_id'] = (int) $classRow['id'];
    }

    if ($fields === []) {
        respond_error('Tidak ada field yang dikirim untuk diupdate', 422);
    }

    try {
        Student::update($id, $fields);
    } catch (PDOException $e) {
        respond_error('Gagal mengupdate data siswa', 500,
            APP_DEBUG ? ['detail' => $e->getMessage()] : null);
    }

    respond(['student' => Student::find($id)], 200, 'Data siswa berhasil diperbarui');
}

// ============================================================ DELETE
if ($method === 'DELETE') {
    if (Student::find($id) === null) {
        respond_error('Siswa tidak ditemukan', 404);
    }

    try {
        $deleted = Student::delete($id);
    } catch (PDOException $e) {
        respond_error('Gagal menghapus siswa', 500,
            APP_DEBUG ? ['detail' => $e->getMessage()] : null);
    }

    respond(['deletedId' => $id], 200, 'Siswa berhasil dihapus');
}

respond_error('Method tidak diizinkan. Gunakan GET, PUT, atau DELETE.', 405);
