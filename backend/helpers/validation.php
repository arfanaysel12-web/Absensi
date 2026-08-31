<?php
/**
 * Attendify - Validasi & sanitasi input.
 * Semua endpoint wajib memvalidasi input sebelum menyentuh model.
 */

declare(strict_types=1);

/**
 * Bersihkan string input: buang tag, trim, batasi panjang.
 */
function clean_str(mixed $value, int $maxLength = 255): string
{
    $string = is_scalar($value) ? (string) $value : '';
    $string = trim(strip_tags($string));

    return mb_substr($string, 0, $maxLength);
}

/**
 * Pastikan field-field wajib ada dan tidak kosong.
 * Return daftar error (kosong = valid).
 */
function require_fields(array $data, array $fields): array
{
    $errors = [];
    foreach ($fields as $field) {
        if (!isset($data[$field]) || trim((string) $data[$field]) === '') {
            $errors[$field] = "Field '$field' wajib diisi";
        }
    }

    return $errors;
}

/**
 * Kumpulkan error validasi dari daftar aturan.
 *
 * Contoh rules:
 * ['email' => 'email', 'nis' => ['max', 20], 'gender' => ['enum', ['Laki-laki','Perempuan']]]
 */
function validate(array $data, array $rules): array
{
    $errors = [];

    foreach ($rules as $field => $rule) {
        $value = isset($data[$field]) ? trim((string) $data[$field]) : '';
        if ($value === '') {
            continue; // kekosongan ditangani require_fields / optional
        }

        if (is_string($rule)) {
            $rule = [$rule];
        }

        // Dukung format bersarang [['enum', [...]]] maupun datar ['enum', [...]]
        if (isset($rule[0]) && is_array($rule[0])) {
            $rule = $rule[0];
        }

        $type = array_shift($rule);

        switch ($type) {
            case 'email':
                if (!filter_var($value, FILTER_VALIDATE_EMAIL)) {
                    $errors[$field] = 'Format email tidak valid';
                }
                break;

            case 'max':
                $len = (int) ($rule[0] ?? 255);
                if (mb_strlen($value) > $len) {
                    $errors[$field] = "Maksimal $len karakter";
                }
                break;

            case 'min':
                $len = (int) ($rule[0] ?? 1);
                if (mb_strlen($value) < $len) {
                    $errors[$field] = "Minimal $len karakter";
                }
                break;

            case 'numeric':
                if (!ctype_digit($value)) {
                    $errors[$field] = 'Harus berupa angka';
                }
                break;

            case 'enum':
                if (!in_array($value, $rule[0] ?? [], true)) {
                    $allowed = implode(', ', $rule[0] ?? []);
                    $errors[$field] = "Nilai harus salah satu dari: $allowed";
                }
                break;

            case 'date':
                $dt = DateTime::createFromFormat('Y-m-d', $value);
                if (!$dt || $dt->format('Y-m-d') !== $value) {
                    $errors[$field] = 'Format tanggal harus Y-m-d';
                }
                break;
        }
    }

    return $errors;
}

/**
 * Konversi nilai boolean dari JSON ("true"/"false"/1/0/bool).
 */
function to_bool(mixed $value): bool
{
    if (is_bool($value)) {
        return $value;
    }
    if (is_numeric($value)) {
        return (int) $value === 1;
    }

    return strtolower((string) $value) === 'true';
}
