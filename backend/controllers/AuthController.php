<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Auth;
use AhlouSuna\Database;
use AhlouSuna\Helpers;
use PDO;

final class AuthController
{
    public static function login(PDO $pdo): never
    {
        $body = Helpers::getJsonBody();
        $identifiant = trim((string) ($body['identifiant'] ?? ''));
        $password = (string) ($body['mot_de_passe'] ?? ($body['password'] ?? ''));
        $device = trim((string) ($body['device'] ?? ($_SERVER['HTTP_USER_AGENT'] ?? 'App')));

        if ($identifiant === '' || $password === '') {
            Helpers::error('Veuillez renseigner l’identifiant et le mot de passe.', 422);
        }

        $stmt = $pdo->prepare('SELECT id, identifiant, nom_complet, mot_de_passe, role FROM utilisateurs WHERE identifiant = :ident LIMIT 1');
        $stmt->execute([':ident' => $identifiant]);
        $user = $stmt->fetch(PDO::FETCH_ASSOC);

        if (!$user || !password_verify($password, $user['mot_de_passe'])) {
            Helpers::error('Identifiant ou mot de passe incorrect.', 401);
        }

        $cfg = Database::getConfig();
        $session = Auth::createSession($pdo, (int) $user['id'], $device, (int) $cfg['session_ttl']);

        AuditLogger::log($pdo, (int) $user['id'], 'connexion', 'utilisateur', (int) $user['id'], 'Connexion du trésorier (' . mb_substr($device, 0, 50) . ')');

        Helpers::ok([
            'token' => $session['token'],
            'expires_at' => $session['expires_at'],
            'user' => [
                'id' => (int) $user['id'],
                'identifiant' => $user['identifiant'],
                'nom_complet' => $user['nom_complet'],
                'role' => $user['role'],
            ],
            'db_driver' => Database::getDriver(),
        ], 'Connexion réussie');
    }

    public static function me(PDO $pdo, array $user): never
    {
        Helpers::ok([
            'user' => [
                'id' => (int) $user['id'],
                'identifiant' => $user['identifiant'],
                'nom_complet' => $user['nom_complet'],
                'role' => $user['role'],
            ],
            'expires_at' => $user['expires_at'],
            'db_driver' => Database::getDriver(),
            'settings' => Database::getSettings($pdo),
        ]);
    }

    public static function logout(PDO $pdo, array $user): never
    {
        AuditLogger::log($pdo, (int) $user['id'], 'deconnexion', 'utilisateur', (int) $user['id'], 'Déconnexion du trésorier');
        Auth::revokeCurrentToken($pdo);
        Helpers::ok(null, 'Déconnexion effectuée.');
    }

    public static function changePassword(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $current = (string) ($body['ancien_mot_de_passe'] ?? ($body['current_password'] ?? ''));
        $new = (string) ($body['nouveau_mot_de_passe'] ?? ($body['new_password'] ?? ''));

        if ($current === '' || $new === '') {
            Helpers::error('Veuillez renseigner l’ancien et le nouveau mot de passe.', 422);
        }
        if (strlen($new) < 6) {
            Helpers::error('Le nouveau mot de passe doit contenir au moins 6 caractères.', 422);
        }

        $stmt = $pdo->prepare('SELECT mot_de_passe FROM utilisateurs WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => (int) $user['id']]);
        $hash = (string) $stmt->fetchColumn();

        if (!password_verify($current, $hash)) {
            Helpers::error('L’ancien mot de passe est incorrect.', 400);
        }

        $newHash = password_hash($new, PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE utilisateurs SET mot_de_passe = :pwd, updated_at = :now WHERE id = :id')
            ->execute([':pwd' => $newHash, ':now' => date('Y-m-d H:i:s'), ':id' => (int) $user['id']]);

        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'utilisateur', (int) $user['id'], 'Changement du mot de passe administrateur');
        Helpers::ok(null, 'Mot de passe mis à jour avec succès.');
    }
}
