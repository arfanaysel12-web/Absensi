<?php
/**
 * Attendify API - POST /api/register.php
 *
 * Body JSON : { "name": string, "email": string, "password": string,
 *               "password_confirmation": string, "role": "siswa"|"guru" }
 * Response  : { success, message, data: { user: {...} } }
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/cors.php';
require_once __DIR__ . '/../helpers/response.php';
require_once __DIR__ . '/../helpers/validation.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../models/User.php';

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    respond_error('Method tidak diizinkan. Gunakan POST.', 405);
}

$body = json_body();

// ---- Validasi input ----
$errors = require_fields($body, ['name', 'email', 'password', 'password_confirmation', 'role']);
if ($errors !== []) {
    respond_error('Semua field wajib diisi', 422, $errors);
}

$errors += validate($body, [
    'name'  => [['min', 2], ['max', 120]],
    'email' => ['email'],
    'password' => [['min', 6]],
    'role' => [['enum', ['siswa', 'guru']]],
]);

// Validasi konfirmasi password
$password         = (string) ($body['password'] ?? '');
$passwordConfirm  = (string) ($body['password_confirmation'] ?? '');
if ($password !== $passwordConfirm) {
    $errors['password_confirmation'] = 'Konfirmasi password tidak cocok';
}

if ($errors !== []) {
    respond_error('Validasi gagal', 422, $errors);
}

$name  = clean_str($body['name'], 120);
$email = strtolower(clean_str($body['email'], 150));
$role  = $body['role'];

// ---- Cek duplikat email ----
if (User::findByEmail($email) !== null) {
    respond_error('Email sudah terdaftar', 409, ['email' => 'Email sudah digunakan']);
}

// ---- Simpan user baru ----
$pdo  = Database::connection();
$hash = password_hash($password, PASSWORD_DEFAULT);

$stmt = $pdo->prepare(
    'INSERT INTO users (name, email, password_hash, role, is_active)
     VALUES (:name, :email, :hash, :role, 1)'
);

$stmt->execute([
    'name'  => $name,
    'email' => $email,
    'hash'  => $hash,
    'role'  => $role,
]);

$newUserId = (int) $pdo->lastInsertId();

$newUser = User::findById($newUserId);

respond([
    'user' => $newUser !== null ? User::toApiFormat($newUser) : null,
], 201, 'Pendaftaran berhasil, silakan login.');
