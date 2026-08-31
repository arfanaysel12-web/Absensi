<?php
/**
 * Attendify - Model Setting (key-value pengaturan aplikasi).
 */

declare(strict_types=1);

require_once __DIR__ . '/../config/database.php';

final class Setting
{
    public static function get(string $key, ?string $default = null): ?string
    {
        $pdo  = Database::connection();
        $stmt = $pdo->prepare('SELECT setting_value FROM settings WHERE setting_key = :k LIMIT 1');
        $stmt->execute(['k' => $key]);
        $row = $stmt->fetch();

        return $row ? $row['setting_value'] : $default;
    }

    public static function all(): array
    {
        $rows = Database::connection()
            ->query('SELECT setting_key, setting_value, description FROM settings ORDER BY setting_key')
            ->fetchAll();

        $result = [];
        foreach ($rows as $row) {
            $result[$row['setting_key']] = [
                'value'       => $row['setting_value'],
                'description' => $row['description'],
            ];
        }

        return $result;
    }
}
