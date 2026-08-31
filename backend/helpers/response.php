<?php
/**
 * Attendify - Helper response JSON yang konsisten.
 *
 * Format envelope:
 * { "success": bool, "message": string, "data": mixed|null, "errors": object|null }
 */

declare(strict_types=1);

function respond(array $data = [], int $code = 200, string $message = 'OK'): never
{
    http_response_code($code);
    echo json_encode([
        'success' => $code < 400,
        'message' => $message,
        'data'    => $data,
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function respond_error(string $message, int $code = 400, ?array $details = null): never
{
    http_response_code($code);
    echo json_encode([
        'success' => false,
        'message' => $message,
        'errors'  => $details === null ? null : (object) $details,
        'data'    => null,
    ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/**
 * Baca body request JSON menjadi array asosiatif.
 */
function json_body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }

    $decoded = json_decode($raw, true);
    if (!is_array($decoded)) {
        respond_error('Format body JSON tidak valid', 400);
    }

    return $decoded;
}

/**
 * Ambil nilai query string dengan default.
 */
function query_param(string $key, ?string $default = null): ?string
{
    $value = $_GET[$key] ?? $default;
    if ($value === null) {
        return null;
    }
    $trimmed = trim((string) $value);

    return $trimmed === '' ? null : $trimmed;
}
