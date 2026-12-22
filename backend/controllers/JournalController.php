<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\Helpers;
use PDO;

final class JournalController
{
    public static function index(PDO $pdo): never
    {
        $limit = max(1, min(300, (int) ($_GET['limit'] ?? 100)));
        $action = trim((string) ($_GET['action'] ?? ''));

        $where = '';
        $params = [];
        if ($action !== '') {
            $where = 'WHERE j.action = :action';
            $params[':action'] = $action;
        }

        $stmt = $pdo->prepare(
            "SELECT j.*, u.identifiant AS user_identifiant
             FROM journal j
             LEFT JOIN utilisateurs u ON u.id = j.utilisateur_id
             {$where}
             ORDER BY j.id DESC
             LIMIT {$limit}"
        );
        $stmt->execute($params);
        $rows = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'action' => $r['action'],
            'entite' => $r['entite'],
            'entite_id' => $r['entite_id'] !== null ? (int) $r['entite_id'] : null,
            'resume' => $r['resume'],
            'detail_avant' => $r['detail_avant'] ? json_decode($r['detail_avant'], true) : null,
            'detail_apres' => $r['detail_apres'] ? json_decode($r['detail_apres'], true) : null,
            'user_identifiant' => $r['user_identifiant'] ?? 'tresorier',
            'created_at' => $r['created_at'],
        ], $stmt->fetchAll(PDO::FETCH_ASSOC));

        Helpers::ok(['journal' => $rows]);
    }
}
