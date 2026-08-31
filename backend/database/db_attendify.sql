-- =====================================================================
-- ATTENDIFY - Database Schema
-- Database : db_attendify
-- Import   : phpMyAdmin (XAMPP/Laragon) atau:
--            mysql -u root -p < backend/database/db_attendify.sql
-- =====================================================================

CREATE DATABASE IF NOT EXISTS db_attendify CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_attendify;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS face_data;
DROP TABLE IF EXISTS attendance;
DROP TABLE IF EXISTS student_cards;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS classes;
DROP TABLE IF EXISTS settings;

SET FOREIGN_KEY_CHECKS = 1;

-- ============================ 1. CLASSES =============================
CREATE TABLE classes (
    id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name       VARCHAR(50) NOT NULL UNIQUE,
    level      VARCHAR(10) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================ 2. STUDENTS ============================
CREATE TABLE students (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nis             VARCHAR(20) NOT NULL UNIQUE,
    name            VARCHAR(100) NOT NULL,
    class_id        INT UNSIGNED NOT NULL,
    gender          ENUM('Laki-laki','Perempuan') NOT NULL,
    phone           VARCHAR(20) NULL,
    address         TEXT NULL,
    face_registered TINYINT(1) NOT NULL DEFAULT 0,
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_students_class FOREIGN KEY (class_id)
        REFERENCES classes (id) ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_students_name  (name),
    INDEX idx_students_class (class_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================= 3. USERS ==============================
CREATE TABLE users (
    id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name             VARCHAR(120) NOT NULL,
    email            VARCHAR(150) NOT NULL UNIQUE,
    password_hash    VARCHAR(255) NOT NULL,
    role             ENUM('admin','guru','siswa') NOT NULL DEFAULT 'guru',
    student_id       INT UNSIGNED NULL,
    is_active        TINYINT(1) NOT NULL DEFAULT 1,
    api_token        VARCHAR(64) NULL,
    token_expires_at DATETIME NULL,
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_users_student FOREIGN KEY (student_id)
        REFERENCES students (id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_users_token (api_token)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ========================= 4. STUDENT CARDS ==========================
CREATE TABLE student_cards (
    id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    student_id INT UNSIGNED NOT NULL,
    card_code  VARCHAR(64) NOT NULL UNIQUE,
    status     ENUM('aktif','hilang','nonaktif') NOT NULL DEFAULT 'aktif',
    issued_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_cards_student FOREIGN KEY (student_id)
        REFERENCES students (id) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_cards_code (card_code),
    INDEX idx_cards_student (student_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =========================== 5. ATTENDANCE ===========================
CREATE TABLE attendance (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    student_id  INT UNSIGNED NOT NULL,
    date        DATE NOT NULL,
    check_in    DATETIME NULL,
    check_out   DATETIME NULL,
    status      ENUM('hadir','terlambat','izin','alfa') NOT NULL DEFAULT 'alfa',
    method      ENUM('qr','face','manual') NOT NULL DEFAULT 'manual',
    note        VARCHAR(255) NULL,
    recorded_by INT UNSIGNED NULL,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_attendance_student_date (student_id, date),
    CONSTRAINT fk_attendance_student FOREIGN KEY (student_id)
        REFERENCES students (id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_attendance_recorder FOREIGN KEY (recorded_by)
        REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_attendance_date   (date),
    INDEX idx_attendance_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =========================== 6. FACE DATA ============================
-- descriptor = JSON embedding wajah, dipakai pada Tahap Face Recognition
CREATE TABLE face_data (
    id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    student_id INT UNSIGNED NOT NULL,
    descriptor TEXT NOT NULL,
    image_path VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_face_student FOREIGN KEY (student_id)
        REFERENCES students (id) ON DELETE CASCADE ON UPDATE CASCADE,
    INDEX idx_face_student (student_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================ 7. SETTINGS ============================
CREATE TABLE settings (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    setting_key   VARCHAR(60) NOT NULL UNIQUE,
    setting_value TEXT NULL,
    description   VARCHAR(255) NULL,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- SEED DATA
-- ================================================================

INSERT INTO classes (id, name, level) VALUES
    (1, 'X RPL 1',  'X'),
    (2, 'X RPL 2',  'X'),
    (3, 'XI RPL 1', 'XI'),
    (4, 'XI RPL 2', 'XI');

INSERT INTO students (id, nis, name, class_id, gender, phone, address, face_registered) VALUES
    (1,  '2210001', 'Arfan Aysel',          3, 'Laki-laki',  '0812-3456-7801', 'Jl. Merdeka No. 12, Bandung',              1),
    (2,  '2210002', 'Bunga Cahyani',        3, 'Perempuan',  '0812-3456-7802', 'Jl. Sukajadi No. 45, Bandung',             1),
    (3,  '2210003', 'Candra Wijaya',        3, 'Laki-laki',  '0812-3456-7803', 'Jl. Cihampelas No. 8, Bandung',            0),
    (4,  '2210004', 'Dewi Lestari',         3, 'Perempuan',  '0812-3456-7804', 'Jl. Setiabudi No. 210, Bandung',           1),
    (5,  '2210005', 'Eko Prasetyo',         3, 'Laki-laki',  '0812-3456-7805', 'Jl. Dipatiukur No. 67, Bandung',           0),
    (6,  '2210006', 'Fitri Handayani',      4, 'Perempuan',  '0812-3456-7806', 'Jl. Dago No. 33, Bandung',                 1),
    (7,  '2210007', 'Gilang Ramadhan',      4, 'Laki-laki',  '0812-3456-7807', 'Jl. Pasteur No. 90, Bandung',              0),
    (8,  '2210008', 'Hana Salsabila',       4, 'Perempuan',  '0812-3456-7808', 'Jl. Riau No. 21, Bandung',                 1),
    (9,  '2210009', 'Indra Kusuma',         1, 'Laki-laki',  '0812-3456-7809', 'Jl. Ashari No. 5, Bandung',                0),
    (10, '2210010', 'Jihan Aulia',          1, 'Perempuan',  '0812-3456-7810', 'Jl. Sumur Bandung No. 14, Bandung',        1),
    (11, '2210011', 'Kevin Ardiansyah',     1, 'Laki-laki',  '0812-3456-7811', 'Jl. Gardujati No. 77, Bandung',            0),
    (12, '2210012', 'Laila Nur Azizah',     2, 'Perempuan',  '0812-3456-7812', 'Jl. Cikutra No. 102, Bandung',             1),
    (13, '2210013', 'Maulana Yusuf',        2, 'Laki-laki',  '0812-3456-7813', 'Jl. Antapani No. 56, Bandung',             0),
    (14, '2210014', 'Nadia Puspita',        2, 'Perempuan',  '0812-3456-7814', 'Jl. Kopo No. 188, Bandung',                1),
    (15, '2210015', 'Oktavianus Sitorus',   2, 'Laki-laki',  '0812-3456-7815', 'Jl. Soekarno Hatta No. 300, Bandung',      0);

INSERT INTO users (name, email, password_hash, role, student_id) VALUES
    ('Budi Santoso, S.Kom', 'admin@attendify.sch.id', '$2y$10$gBUVYMp3LyCQDqr3VxzSfuYvj/VTX.OQuL6EA3/evP2tYf0Dk/4H6', 'admin', NULL),
    ('Siti Rahayu, M.Pd',   'guru@attendify.sch.id',  '$2y$10$k3krtBCuWvV0F4/x6VkqiejNzieM1WQdWuuHZM9pRfDzeGuoWS.x2', 'guru',  NULL),
    ('Arfan Aysel',         'siswa@attendify.sch.id', '$2y$10$oLKDppzT/xSHme6kaeeVuuw4T6wQ9liMk7YUQQAOcYk/H4vyWZ8F.', 'siswa', 1);
-- Password: admin123 | guru123 | siswa123

INSERT INTO student_cards (student_id, card_code, status) VALUES
    (1,  'ATD-2210001', 'aktif'),
    (2,  'ATD-2210002', 'aktif'),
    (3,  'ATD-2210003', 'aktif'),
    (4,  'ATD-2210004', 'aktif'),
    (5,  'ATD-2210005', 'nonaktif'),
    (6,  'ATD-2210006', 'aktif'),
    (7,  'ATD-2210007', 'aktif'),
    (8,  'ATD-2210008', 'aktif'),
    (9,  'ATD-2210009', 'aktif'),
    (10, 'ATD-2210010', 'aktif'),
    (11, 'ATD-2210011', 'hilang'),
    (12, 'ATD-2210012', 'aktif'),
    (13, 'ATD-2210013', 'aktif'),
    (14, 'ATD-2210014', 'aktif'),
    (15, 'ATD-2210015', 'aktif');

INSERT INTO face_data (student_id, descriptor) VALUES
    (1, '[0.11, -0.24, 0.05, 0.32, -0.18]'),
    (2, '[0.07, -0.31, 0.12, 0.28, -0.09]'),
    (4, '[0.19, -0.12, 0.02, 0.41, -0.27]'),
    (6, '[0.03, -0.44, 0.16, 0.22, -0.13]'),
    (8, '[0.25, -0.06, 0.09, 0.35, -0.20]');

-- Riwayat absensi 7 hari terakhir (hari Minggu dilewati).
-- Pola deterministik agar data realistis & konsisten untuk testing.
-- Jam masuk 07:30 -> hadir: check-in 07:25-07:54, terlambat: 07:56-08:10.
INSERT INTO attendance (student_id, date, check_in, status, method)
SELECT
    r.sid,
    r.dt,
    CASE
        WHEN r.status IN ('hadir', 'terlambat')
            THEN TIMESTAMP(r.dt, ADDTIME('07:25:00', SEC_TO_TIME(r.minute * 60)))
        ELSE NULL
    END,
    r.status,
    IF(r.status IN ('izin', 'alfa'), 'manual',
        ELT(1 + ((r.sid + r.idx) MOD 3), 'qr', 'face', 'manual'))
FROM (
    SELECT
        g.sid,
        g.dt,
        g.idx,
        CASE
            WHEN g.dice >= 10     THEN 'alfa'
            WHEN g.dice = 9       THEN 'izin'
            WHEN g.late_roll = 0  THEN 'terlambat'
            ELSE 'hadir'
        END AS status,
        CASE
            WHEN g.dice >= 10 OR g.dice = 9 THEN 0
            WHEN g.late_roll = 0            THEN 31 + ((g.sid + g.idx) MOD 15)
            ELSE ((g.sid * 3 + g.idx * 7) MOD 30)
        END AS minute
    FROM (
        SELECT s.id AS sid,
               d.dt AS dt,
               d.idx AS idx,
               (s.id * 5 + d.idx * 11) MOD 12 AS dice,
               (s.id + d.idx * 2) MOD 7       AS late_roll
        FROM students s
        CROSS JOIN (
            SELECT CURDATE()                                AS dt, 0 AS idx
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 1 DAY), 1
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 2 DAY), 2
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 3 DAY), 3
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 4 DAY), 4
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 5 DAY), 5
            UNION ALL SELECT DATE_SUB(CURDATE(), INTERVAL 6 DAY), 6
        ) d
        WHERE WEEKDAY(d.dt) <> 6
    ) g
) r;

-- ================================================================
-- SETTINGS
-- ================================================================
INSERT INTO settings (setting_key, setting_value, description) VALUES
    ('school_name',   'SMK Nusantara Cendekia', 'Nama sekolah'),
    ('academic_year', '2025/2026',              'Tahun ajaran aktif'),
    ('semester',      'Ganjil',                 'Semester aktif'),
    ('check_in_time', '07:30:00',               'Batas jam masuk (lebih = terlambat)'),
    ('check_out_time','16:00:00',               'Jam minimal pulang');

