<?php
declare(strict_types=1);

namespace AhlouSuna;

use PDO;

final class AuditLogger
{
    public static function log(
        PDO $pdo,
        ?int $userId,
        string $action,
        string $entite,
        ?int $entiteId,
        string $resume,
        ?array $avant = null,
        ?array $apres = null
    ): void {
        $stmt = $pdo->prepare(
            'INSERT INTO journal (utilisateur_id, action, entite, entite_id, resume, detail_avant, detail_apres, created_at)
             VALUES (:uid, :action, :entite, :entite_id, :resume, :avant, :apres, :now)'
        );
        $stmt->execute([
            ':uid' => $userId,
            ':action' => $action,
            ':entite' => $entite,
            ':entite_id' => $entiteId,
            ':resume' => mb_substr($resume, 0, 250),
            ':avant' => $avant !== null ? json_encode($avant, JSON_UNESCAPED_UNICODE) : null,
            ':apres' => $apres !== null ? json_encode($apres, JSON_UNESCAPED_UNICODE) : null,
            ':now' => date('Y-m-d H:i:s'),
        ]);
    }
}
