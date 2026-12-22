<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Database;
use AhlouSuna\Helpers;
use PDO;

final class SettingsController
{
    public static function show(PDO $pdo): never
    {
        Helpers::ok([
            'settings' => Database::getSettings($pdo),
            'db_driver' => Database::getDriver(),
        ]);
    }

    public static function update(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $allowed = ['association_nom', 'association_sous_titre', 'association_adresse', 'association_telephone', 'nom_tresorier', 'nom_president'];
        $isMysql = $pdo->getAttribute(PDO::ATTR_DRIVER_NAME) === 'mysql';
        $sql = $isMysql
            ? 'INSERT INTO parametres (cle, valeur) VALUES (:k, :v) ON DUPLICATE KEY UPDATE valeur = VALUES(valeur)'
            : 'INSERT INTO parametres (cle, valeur) VALUES (:k, :v) ON CONFLICT(cle) DO UPDATE SET valeur = excluded.valeur';
        $stmt = $pdo->prepare($sql);

        $updated = [];
        foreach ($allowed as $key) {
            if (array_key_exists($key, $body)) {
                $val = trim((string) $body[$key]);
                $stmt->execute([':k' => $key, ':v' => $val]);
                $updated[$key] = $val;
            }
        }

        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'parametres', null, 'Mise à jour des paramètres de l’association', null, $updated);
        Helpers::ok(['settings' => Database::getSettings($pdo)], 'Paramètres enregistrés.');
    }
}
