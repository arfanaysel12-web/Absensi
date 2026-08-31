<?php
/**
 * Attendify - Model User (login & token).
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/database.php';

final class User
{
    public static function findByEmail(string $email): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT id, name, email, password_hash, role, student_id, is_active
             FROM users
             WHERE email = :email
             LIMIT 1'
        );
        $stmt->execute(['email' => strtolower($email)]);
        $row = $stmt->fetch();

        return $row ?: null;
    }

    public static function findById(int $id): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT id, name, email, role, student_id, is_active
             FROM users WHERE id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();

        return $row ?: null;
    }

    /**
     * Simpan token API baru untuk user.
     */
    public static function saveToken(int $userId, string $token, int $ttlHours): string
    {
        $expires = (new DateTimeImmutable("+{$ttlHours} hours"))->format('Y-m-d H:i:s');

        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'UPDATE users SET api_token = :token, token_expires_at = :expires WHERE id = :id'
        );
        $stmt->execute([
            'token'   => $token,
            'expires' => $expires,
            'id'      => $userId,
        ]);

        return $expires;
    }

    /**
     * Validasi Bearer token. Return data user bila valid, null jika tidak.
     */
    public static function validateToken(?string $token): ?array
    {
        if ($token === null || strlen($token) < 16) {
            return null;
        }

        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT id, name, email, role, student_id, token_expires_at
             FROM users
             WHERE api_token = :token AND is_active = 1
             LIMIT 1'
        );
        $stmt->execute(['token' => $token]);
        $user = $stmt->fetch();

        if (!$user) {
            return null;
        }
        if (strtotime((string) $user['token_expires_at']) < time()) {
            return null;
        }
        unset($user['token_expires_at']);

        return $user;
    }

    /**
     * Ambil token dari header Authorization: Bearer xxx.
     */
    public static function bearerToken(): ?string
    {
        $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
        if (preg_match('/Bearer\s+(\S+)/i', $header, $m)) {
            return $m[1];
        }

        return null;
    }

    /**
     * Ubah row DB menjadi format JSON yang dikonsumsi Flutter.
     */
    public static function toApiFormat(array $row): array
    {
        return [
            'id'        => (int) $row['id'],
            'name'      => $row['name'],
            'email'     => $row['email'],
            'role'      => $row['role'],
            'studentId' => $row['student_id'] !== null ? (int) $row['student_id'] : null,
        ];
    }
}
