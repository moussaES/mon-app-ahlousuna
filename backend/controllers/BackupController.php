<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Database;
use PDO;

final class BackupController
{
    public static function download(PDO $pdo, array $user): never
    {
        $tables = ['parametres', 'membres', 'collectes', 'cotisations', 'evenements', 'soutiens', 'journal'];
        $format = strtolower((string) ($_GET['format'] ?? 'sql'));
        $stamp = date('Y-m-d_His');

        AuditLogger::log($pdo, (int) $user['id'], 'sauvegarde', 'systeme', null, "Téléchargement de la sauvegarde ({$format})");

        if ($format === 'json') {
            $dump = [
                'application' => 'Ahlou Suna',
                'exported_at' => date('c'),
                'driver' => Database::getDriver(),
                'tables' => [],
            ];
            foreach ($tables as $t) {
                $dump['tables'][$t] = $pdo->query("SELECT * FROM {$t}")->fetchAll(PDO::FETCH_ASSOC);
            }
            header('Content-Type: application/json; charset=utf-8');
            header("Content-Disposition: attachment; filename=\"sauvegarde_ahlou_suna_{$stamp}.json\"");
            echo json_encode($dump, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
            exit;
        }

        // Export SQL standard compatible MySQL / SQLite
        $out = "-- Sauvegarde Ahlou Suna\n";
        $out .= '-- Date : ' . date('d/m/Y H:i:s') . "\n";
        $out .= '-- Moteur actif : ' . Database::getDriver() . "\n\n";

        foreach ($tables as $t) {
            $rows = $pdo->query("SELECT * FROM {$t}")->fetchAll(PDO::FETCH_ASSOC);
            $out .= "-- Table: {$t} (" . count($rows) . " lignes)\n";
            foreach ($rows as $r) {
                $cols = implode(', ', array_map(static fn(string $c): string => "`{$c}`", array_keys($r)));
                $vals = implode(', ', array_map(static function (mixed $v) use ($pdo): string {
                    if ($v === null) {
                        return 'NULL';
                    }
                    if (is_int($v) || is_float($v)) {
                        return (string) $v;
                    }
                    return $pdo->quote((string) $v);
                }, array_values($r)));
                $out .= "INSERT INTO `{$t}` ({$cols}) VALUES ({$vals});\n";
            }
            $out .= "\n";
        }

        header('Content-Type: application/sql; charset=utf-8');
        header("Content-Disposition: attachment; filename=\"sauvegarde_ahlou_suna_{$stamp}.sql\"");
        echo $out;
        exit;
    }
}
