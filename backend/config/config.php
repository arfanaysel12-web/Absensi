<?php
/**
 * Attendify - Konfigurasi aplikasi & database.
 * Sesuaikan kredensial dengan environment XAMPP/Laragon Anda.
 */

declare(strict_types=1);

// ---- Aplikasi ----
define('APP_NAME', 'Attendify API');
define('APP_VERSION', '1.0.0');

// Tampilkan detail error saat development (false untuk production)
define('APP_DEBUG', true);

// ---- Database MySQL (default XAMPP/Laragon) ----
define('DB_HOST', '127.0.0.1');
define('DB_PORT', 3306);
define('DB_NAME', 'db_attendify');
define('DB_USER', 'root');
define('DB_PASS', '');

// ---- Lainnya ----
date_default_timezone_set('Asia/Jakarta');

// Masa aktif token login (jam)
define('TOKEN_TTL_HOURS', 24);
