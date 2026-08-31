<?php
/**
 * Attendify - Model Student.
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/database.php';

final class Student
{
    /**
     * Kolom SELECT standar (format ramah Flutter).
     */
    private const COLUMNS = '
        s.id,
        s.nis,
        s.name,
        c.name AS class_name,
        s.class_id,
        s.gender,
        COALESCE(s.phone, \'\')      AS phone,
        COALESCE(s.address, \'\')    AS address,
        s.face_registered
    ';

    /**
     * Rasio kehadiran = (hadir + terlambat) / total catatan bulan berjalan.
     */
    private const RATE_SQL = '
        (
            SELECT IFNULL(
                ROUND(
                    SUM(CASE WHEN a.status IN (\'hadir\',\'terlambat\') THEN 1 ELSE 0 END) * 1.0
                    / NULLIF(COUNT(a.id), 0), 2),
                0)
            FROM attendance a
            WHERE a.student_id = s.id
              AND MONTH(a.date) = MONTH(CURDATE())
              AND YEAR(a.date)  = YEAR(CURDATE())
        ) AS attendance_rate
    ';

    public static function all(?string $search = null, ?string $className = null, int $limit = 200): array
    {
        $pdo   = Database::connection();
        $sql   = 'SELECT ' . self::COLUMNS . ', ' . self::RATE_SQL . '
                  FROM students s
                  JOIN classes c ON c.id = s.class_id
                  WHERE 1 = 1';
        $params = [];

        if ($search !== null) {
            $sql .= ' AND (s.name LIKE :q_name OR s.nis LIKE :q_nis OR c.name LIKE :q_class)';
            $params['q_name']  = "%{$search}%";
            $params['q_nis']   = "%{$search}%";
            $params['q_class'] = "%{$search}%";
        }
        if ($className !== null && $className !== 'Semua Kelas') {
            $sql .= ' AND c.name = :class';
            $params['class'] = $className;
        }

        $sql .= ' ORDER BY s.name ASC LIMIT :lim';
        $stmt = $pdo->prepare($sql);
        $stmt->bindValue(':lim', max(1, min($limit, 500)), PDO::PARAM_INT);
        foreach ($params as $key => $value) {
            $stmt->bindValue(":{$key}", $value);
        }
        $stmt->execute();

        return array_map([self::class, 'toApiFormat'], $stmt->fetchAll());
    }

    public static function find(int $id): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'SELECT ' . self::COLUMNS . ', ' . self::RATE_SQL . '
             FROM students s
             JOIN classes c ON c.id = s.class_id
             WHERE s.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();

        return $row ? self::toApiFormat($row) : null;
    }

    public static function findByNis(string $nis): ?array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare('SELECT id FROM students WHERE nis = :nis LIMIT 1');
        $stmt->execute(['nis' => $nis]);
        $row = $stmt->fetch();

        return $row ?: null;
    }

    public static function create(array $data): int
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            'INSERT INTO students (nis, name, class_id, gender, phone, address)
             VALUES (:nis, :name, :class_id, :gender, :phone, :address)'
        );
        $stmt->execute([
            'nis'      => $data['nis'],
            'name'     => $data['name'],
            'class_id' => $data['class_id'],
            'gender'   => $data['gender'],
            'phone'    => $data['phone'] !== '' ? $data['phone'] : null,
            'address'  => $data['address'] !== '' ? $data['address'] : null,
        ]);

        return (int) $pdo->lastInsertId();
    }

    public static function update(int $id, array $fields): bool
    {
        $allowed = ['nis', 'name', 'class_id', 'gender', 'phone', 'address', 'face_registered'];
        $sets    = [];
        $params  = ['id' => $id];

        foreach ($fields as $column => $value) {
            if (!in_array($column, $allowed, true)) {
                continue;
            }
            $sets[]           = "{$column} = :set_{$column}";
            $params["set_{$column}"] = $value;
        }

        if ($sets === []) {
            return false;
        }

        $pdo  = Database::connection();
        $stmt = $pdo->prepare('UPDATE students SET ' . implode(', ', $sets) . ' WHERE id = :id');

        return $stmt->execute($params);
    }

    public static function delete(int $id): bool
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare('DELETE FROM students WHERE id = :id');
        $stmt->execute(['id' => $id]);

        return $stmt->rowCount() > 0;
    }

    public static function setFaceRegistered(int $id, bool $registered): bool
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare('UPDATE students SET face_registered = :v WHERE id = :id');
        $stmt->execute(['v' => $registered ? 1 : 0, 'id' => $id]);

        return $stmt->rowCount() > 0;
    }

    /**
     * Rekap status absensi seorang siswa (7 hari terakhir).
     */
    public static function recap(int $studentId): array
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare(
            "SELECT
                SUM(status = 'hadir')      AS hadir,
                SUM(status = 'terlambat')  AS terlambat,
                SUM(status = 'izin')       AS izin,
                SUM(status = 'alfa')       AS alfa
             FROM attendance
             WHERE student_id = :id
               AND date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)"
        );
        $stmt->execute(['id' => $studentId]);
        $row = $stmt->fetch() ?: [];

        return [
            'hadir'     => (int) ($row['hadir'] ?? 0),
            'terlambat' => (int) ($row['terlambat'] ?? 0),
            'izin'      => (int) ($row['izin'] ?? 0),
            'alfa'      => (int) ($row['alfa'] ?? 0),
        ];
    }

    /**
     * Format row DB -> JSON untuk Flutter (sesuai model Student.dart).
     */
    public static function toApiFormat(array $row): array
    {
        return [
            'id'              => (int) $row['id'],
            'nis'             => $row['nis'],
            'name'            => $row['name'],
            'className'       => $row['class_name'],
            'classId'         => (int) $row['class_id'],
            'gender'          => $row['gender'],
            'phone'           => $row['phone'],
            'address'         => $row['address'],
            'faceRegistered'  => (bool) $row['face_registered'],
            'attendanceRate'  => (float) $row['attendance_rate'],
        ];
    }
}
