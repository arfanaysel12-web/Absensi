<?php
/**
 * Attendify - Model Attendance (absensi, riwayat, statistik dashboard).
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/database.php';

final class Attendance
{
    /**
     * Cari catatan absensi siswa pada tanggal tertentu.
     */
    public static function findOnDate(int $studentId, string $date): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT * FROM attendance WHERE student_id = :sid AND date = :date LIMIT 1'
        );
        $stmt->execute(['sid' => $studentId, 'date' => $date]);
        $row = $stmt->fetch();

        return $row ?: null;
    }

    /**
     * Logika inti check-in (dipakai attendance.php & scan_card.php).
     *
     * Aturan:
     * - Belum ada catatan  -> INSERT hadir/terlambat sesuai jam masuk.
     * - Catatan 'alfa'     -> UPDATE menjadi hadir/terlambat.
     * - Sudah hadir/telat  -> ditolak (sudah absen).
     * - Status 'izin'      -> ditolak (butuh persetujuan admin).
     *
     * Return: [ok(bool), httpCode(int), payload(array)]
     */
    public static function processCheckIn(array $student, string $method, ?int $recordedBy = null): array
    {
        $pdo    = Database::connection();
        $today  = date('Y-m-d');
        $now    = date('Y-m-d H:i:s');

        // Ambil jam masuk dari settings
        $stmtSetting = $pdo->prepare(
            "SELECT setting_value FROM settings WHERE setting_key = 'check_in_time' LIMIT 1"
        );
        $stmtSetting->execute();
        $rowSetting   = $stmtSetting->fetch();
        $checkInTime  = $rowSetting['setting_value'] ?? '07:30:00';

        $status   = ($now > $today . ' ' . $checkInTime) ? 'terlambat' : 'hadir';
        $existing = self::findOnDate((int) $student['id'], $today);

        if ($existing !== null && in_array($existing['status'], ['hadir', 'terlambat'], true)) {
            return [false, 409, [
                'alreadyCheckedIn' => true,
                'record'           => self::findById((int) $existing['id']),
                'studentName'      => $student['name'],
                'detail'           => 'Sudah melakukan absensi hari ini pada '
                    . substr((string) $existing['check_in'], 11, 5),
            ]];
        }

        if ($existing !== null && $existing['status'] === 'izin') {
            return [false, 409, [
                'alreadyCheckedIn' => false,
                'record'           => self::findById((int) $existing['id']),
                'studentName'      => $student['name'],
                'detail'           => 'Siswa tercatat IZIN hari ini, scan tidak dapat diproses',
            ]];
        }

        if ($existing === null) {
            $stmt = $pdo->prepare(
                'INSERT INTO attendance (student_id, date, check_in, status, method, recorded_by)
                 VALUES (:sid, :date, :check_in, :status, :method, :by)'
            );
            $stmt->execute([
                'sid'      => (int) $student['id'],
                'date'     => $today,
                'check_in' => $now,
                'status'   => $status,
                'method'   => $method,
                'by'       => $recordedBy,
            ]);
            $recordId = (int) $pdo->lastInsertId();
        } else {
            // status sebelumnya 'alfa' -> update
            $stmt = $pdo->prepare(
                'UPDATE attendance
                 SET check_in = :check_in, status = :status, method = :method, recorded_by = :by,
                     note = NULL
                 WHERE id = :rid'
            );
            $stmt->execute([
                'check_in' => $now,
                'status'   => $status,
                'method'   => $method,
                'by'       => $recordedBy,
                'rid'      => $existing['id'],
            ]);
            $recordId = (int) $existing['id'];
        }

        $record = self::findById($recordId);

        return [true, 200, [
            'alreadyCheckedIn' => false,
            'status'           => $status,
            'time'             => date('H:i:s'),
            'record'           => $record,
            'student'          => [
                'id'        => (int) $student['id'],
                'nis'       => $student['nis'] ?? '',
                'name'      => $student['name'],
                'className' => $student['class_name'] ?? '',
            ],
        ]];
    }

    public static function findById(int $id): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT a.*, s.name AS student_name, c.name AS class_name
             FROM attendance a
             JOIN students s ON s.id = a.student_id
             JOIN classes  c ON c.id = s.class_id
             WHERE a.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();

        return $row ? self::toApiFormat($row) : null;
    }

    /**
     * Riwayat absensi dengan filter fleksibel.
     */
    public static function history(array $filters = []): array
    {
        $pdo    = Database::connection();
        $sql    = "SELECT a.id, a.student_id, s.name AS student_name, c.name AS class_name,
                          a.date, a.check_in, a.status, a.method
                   FROM attendance a
                   JOIN students s ON s.id = a.student_id
                   JOIN classes  c ON c.id = s.class_id
                   WHERE 1 = 1";
        $params = [];

        if (!empty($filters['student_id'])) {
            $sql .= ' AND a.student_id = :sid';
            $params['sid'] = (int) $filters['student_id'];
        }
        if (!empty($filters['status'])) {
            $sql .= ' AND a.status = :status';
            $params['status'] = $filters['status'];
        }
        if (!empty($filters['class'])) {
            $sql .= ' AND c.name = :class';
            $params['class'] = $filters['class'];
        }
        if (!empty($filters['date_from'])) {
            $sql .= ' AND a.date >= :from';
            $params['from'] = $filters['date_from'];
        }
        if (!empty($filters['date_to'])) {
            $sql .= ' AND a.date <= :to';
            $params['to'] = $filters['date_to'];
        }

        $limit = max(1, min((int) ($filters['limit'] ?? 100), 500));
        $sql  .= ' ORDER BY a.date DESC, a.id DESC LIMIT ' . $limit;

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);

        return array_map([self::class, 'toApiFormat'], $stmt->fetchAll());
    }

    /**
     * Absensi pada satu tanggal (untuk aktivitas terbaru dashboard).
     */
    public static function recordsOnDate(string $date, int $limit = 20): array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            "SELECT a.id, a.student_id, s.name AS student_name, c.name AS class_name,
                    a.date, a.check_in, a.status, a.method
             FROM attendance a
             JOIN students s ON s.id = a.student_id
             JOIN classes  c ON c.id = s.class_id
             WHERE a.date = :date
             ORDER BY a.check_in DESC
             LIMIT :lim"
        );
        $stmt->bindValue(':date', $date);
        $stmt->bindValue(':lim', $limit, PDO::PARAM_INT);
        $stmt->execute();

        return array_map([self::class, 'toApiFormat'], $stmt->fetchAll());
    }

    /**
     * Statistik dashboard untuk admin/guru.
     */
    public static function dashboardStats(): array
    {
        $pdo = Database::connection();

        // Ringkasan hari ini
        $todayStmt = $pdo->query(
            "SELECT
                COUNT(*)                                   AS total,
                SUM(status = 'hadir')                      AS hadir,
                SUM(status = 'terlambat')                  AS terlambat,
                SUM(status = 'izin')                       AS izin,
                SUM(status = 'alfa')                       AS alfa
             FROM attendance WHERE date = CURDATE()"
        );
        $today = $todayStmt->fetch() ?: [];

        $totalStudents = (int) $pdo->query('SELECT COUNT(*) AS n FROM students')->fetch()['n'];

        // Tren 7 hari (Minggu dilewati)
        $trendStmt = $pdo->query(
            "SELECT
                DATE_FORMAT(a.date, '%Y-%m-%d') AS date,
                DAYNAME(a.date)                 AS day_name,
                COUNT(*)                        AS total,
                SUM(a.status = 'hadir')         AS hadir,
                SUM(a.status = 'terlambat')     AS terlambat,
                SUM(a.status = 'izin')          AS izin,
                SUM(a.status = 'alfa')          AS alfa
             FROM attendance a
             WHERE a.date >= DATE_SUB(CURDATE(), INTERVAL 6 DAY)
             GROUP BY a.date, DAYNAME(a.date)
             ORDER BY a.date ASC"
        );

        $trend = array_map(static fn (array $row): array => [
            'date'      => $row['date'],
            'dayName'   => $row['day_name'],
            'total'     => (int) $row['total'],
            'hadir'     => (int) $row['hadir'],
            'terlambat' => (int) $row['terlambat'],
            'izin'      => (int) $row['izin'],
            'alfa'      => (int) $row['alfa'],
        ], $trendStmt->fetchAll());

        $present  = (int) ($today['hadir'] ?? 0) + (int) ($today['terlambat'] ?? 0);
        $recorded = (int) ($today['total'] ?? 0);

        return [
            'today'         => [
                'total'   => $recorded,
                'hadir'   => (int) ($today['hadir'] ?? 0),
                'terlambat' => (int) ($today['terlambat'] ?? 0),
                'izin'    => (int) ($today['izin'] ?? 0),
                'alfa'    => (int) ($today['alfa'] ?? 0),
            ],
            'attendanceRate' => $recorded > 0 ? round($present / $recorded, 2) : 0.0,
            'totalStudents'  => $totalStudents,
            'weeklyTrend'    => $trend,
        ];
    }

    /**
     * Statistik dashboard untuk siswa.
     */
    public static function studentStats(int $studentId): array
    {
        $pdo  = Database::connection();

        $stmt = $pdo->prepare(
            'SELECT a.*, s.name AS student_name, c.name AS class_name
             FROM attendance a
             JOIN students s ON s.id = a.student_id
             JOIN classes  c ON c.id = s.class_id
             WHERE a.student_id = :sid AND a.date = CURDATE()
             LIMIT 1'
        );
        $stmt->execute(['sid' => $studentId]);
        $todayRow = $stmt->fetch();

        $recapStmt = $pdo->prepare(
            "SELECT
                COUNT(*)                                   AS total,
                SUM(status = 'hadir')                      AS hadir,
                SUM(status = 'terlambat')                  AS terlambat,
                SUM(status = 'izin')                       AS izin,
                SUM(status = 'alfa')                       AS alfa
             FROM attendance
             WHERE student_id = :sid
               AND MONTH(date) = MONTH(CURDATE())
               AND YEAR(date)  = YEAR(CURDATE())"
        );
        $recapStmt->execute(['sid' => $studentId]);
        $recap = $recapStmt->fetch() ?: [];

        $total  = (int) ($recap['total'] ?? 0);
        $hadir  = (int) ($recap['hadir'] ?? 0);
        $telat  = (int) ($recap['terlambat'] ?? 0);

        return [
            'todayRecord' => $todayRow ? self::toApiFormat($todayRow) : null,
            'monthlyRecap' => [
                'total'     => $total,
                'hadir'     => $hadir,
                'terlambat' => $telat,
                'izin'      => (int) ($recap['izin'] ?? 0),
                'alfa'      => (int) ($recap['alfa'] ?? 0),
            ],
            'attendanceRate' => $total > 0 ? round(($hadir + $telat) / $total, 2) : 0.0,
        ];
    }

    /**
     * Row DB -> JSON untuk Flutter (sesuai model AttendanceRecord.dart).
     */
    public static function toApiFormat(array $row): array
    {
        return [
            'id'          => (int) $row['id'],
            'studentId'   => (int) $row['student_id'],
            'studentName' => $row['student_name'] ?? '',
            'className'   => $row['class_name'] ?? '',
            'date'        => $row['date'],
            'checkIn'     => $row['check_in'] ?? null,
            'status'      => $row['status'],
            'method'      => $row['method'],
        ];
    }
}
