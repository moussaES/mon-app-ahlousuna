<?php
declare(strict_types=1);

namespace AhlouSuna;

use PDO;

final class Auth
{
    public static function extractToken(): string
    {
        $headers = function_exists('getallheaders') ? getallheaders() : [];
        $authHeader = $headers['Authorization']
            ?? $headers['authorization']
            ?? ($_SERVER['HTTP_AUTHORIZATION'] ?? '')
            ?? ($_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');

        if (preg_match('/Bearer\s+(.+)/i', $authHeader, $m)) {
            return trim($m[1]);
        }
        if (!empty($_GET['token']) && is_string($_GET['token'])) {
            return trim($_GET['token']);
        }
        return '';
    }

    public static function createSession(PDO $pdo, int $userId, string $deviceInfo, int $ttl): array
    {
        // Purger les sessions expirées
        $pdo->prepare('DELETE FROM sessions WHERE expires_at < :now')
            ->execute([':now' => date('Y-m-d H:i:s')]);

        $token = bin2hex(random_bytes(32));
        $tokenHash = hash('sha256', $token);
        $expiresAt = date('Y-m-d H:i:s', time() + $ttl);

        $stmt = $pdo->prepare(
            'INSERT INTO sessions (utilisateur_id, token_hash, device_info, expires_at, created_at)
             VALUES (:uid, :hash, :device, :expires, :now)'
        );
        $stmt->execute([
            ':uid' => $userId,
            ':hash' => $tokenHash,
            ':device' => mb_substr($deviceInfo, 0, 185),
            ':expires' => $expiresAt,
            ':now' => date('Y-m-d H:i:s'),
        ]);

        return [
            'token' => $token,
            'expires_at' => $expiresAt,
        ];
    }

    public static function getAuthenticatedUser(PDO $pdo): ?array
    {
        $token = self::extractToken();
        if ($token === '') {
            return null;
        }
        $tokenHash = hash('sha256', $token);
        $stmt = $pdo->prepare(
            'SELECT u.id, u.identifiant, u.nom_complet, u.role, s.id AS session_id, s.expires_at
             FROM sessions s
             INNER JOIN utilisateurs u ON u.id = s.utilisateur_id
             WHERE s.token_hash = :hash AND s.expires_at >= :now
             LIMIT 1'
        );
        $stmt->execute([
            ':hash' => $tokenHash,
            ':now' => date('Y-m-d H:i:s'),
        ]);
        $user = $stmt->fetch(PDO::FETCH_ASSOC);
        return $user ?: null;
    }

    public static function requireUser(PDO $pdo): array
    {
        $user = self::getAuthenticatedUser($pdo);
        if (!$user) {
            Helpers::error('Session expirée ou non authentifiée. Veuillez vous reconnecter.', 401);
        }
        return $user;
    }

    public static function isAdmin(array $user): bool
    {
        $role = strtolower((string) ($user['role'] ?? ''));
        return $role === 'admin' || $role === 'tresorier';
    }

    public static function requireAdmin(array $user): void
    {
        if (!self::isAdmin($user)) {
            Helpers::error('Accès refusé : action réservée à l’administrateur.', 403);
        }
    }

    public static function revokeCurrentToken(PDO $pdo): void
    {
        $token = self::extractToken();
        if ($token === '') {
            return;
        }
        $pdo->prepare('DELETE FROM sessions WHERE token_hash = :hash')
            ->execute([':hash' => hash('sha256', $token)]);
    }
}
