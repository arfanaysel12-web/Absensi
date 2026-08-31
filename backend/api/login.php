<?php
/**
 * Attendify API - POST /api/login.php
 *
 * Body JSON : { "email": string, "password": string }
 * Response  : { success, message, data: { user: {...}, token, expiresAt } }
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
$errors = require_fields($body, ['email', 'password']);
$errors += validate($body, [
    'email'    => ['email'],
    'password' => [['min', 6]],
]);
if ($errors !== []) {
    respond_error('Validasi gagal', 422, $errors);
}

$email    = strtolower(clean_str($body['email'], 150));
$password = (string) $body['password'];

// ---- Cari user & verifikasi password ----
$user = User::findByEmail($email);

if ($user === null || !password_verify($password, $user['password_hash'])) {
    // Delay kecil untuk memperlambat brute force
    usleep(400000);
    respond_error('Email atau password salah', 401);
}

if ((int) $user['is_active'] !== 1) {
    respond_error('Akun Anda dinonaktifkan. Hubungi administrator.', 403);
}

// ---- Buat token ----
$token     = bin2hex(random_bytes(16));
$expiresAt = User::saveToken((int) $user['id'], $token, TOKEN_TTL_HOURS);

respond([
    'user'      => User::toApiFormat($user),
    'token'     => $token,
    'expiresAt' => $expiresAt,
], 200, 'Login berhasil');
