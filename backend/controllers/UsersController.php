<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class UsersController
{
    public static function index(PDO $pdo): never
    {
        $stmt = $pdo->query(
            'SELECT id, identifiant, nom_complet, role, created_at
             FROM utilisateurs
             ORDER BY id DESC'
        );
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        foreach ($rows as &$r) {
            $r['id'] = (int) $r['id'];
        }
        Helpers::ok($rows);
    }

    public static function store(PDO $pdo, array $admin): never
    {
        $body = Helpers::getJsonBody();
        $identifiant = trim((string) ($body['identifiant'] ?? ''));
        $nomComplet = trim((string) ($body['nom_complet'] ?? ''));
        $password = (string) ($body['mot_de_passe'] ?? ($body['password'] ?? ''));
        $isAdmin = !empty($body['is_admin']) || strtolower((string) ($body['role'] ?? '')) === 'admin';
        $role = $isAdmin ? 'admin' : 'adjoint';

        if ($identifiant === '' || $nomComplet === '' || $password === '') {
            Helpers::error('Veuillez renseigner l’identifiant, le nom complet et le mot de passe.', 422);
        }
        if (strlen($password) < 6) {
            Helpers::error('Le mot de passe doit contenir au moins 6 caractères.', 422);
        }

        $check = $pdo->prepare('SELECT id FROM utilisateurs WHERE identifiant = :ident LIMIT 1');
        $check->execute([':ident' => $identifiant]);
        if ($check->fetchColumn()) {
            Helpers::error('Cet identifiant est déjà utilisé.', 409);
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO utilisateurs (identifiant, nom_complet, mot_de_passe, role, created_at, updated_at)
             VALUES (:ident, :nom, :pwd, :role, :created, :updated)'
        );
        $stmt->execute([
            ':ident' => $identifiant,
            ':nom' => $nomComplet,
            ':pwd' => password_hash($password, PASSWORD_BCRYPT),
            ':role' => $role,
            ':created' => $now,
            ':updated' => $now,
        ]);
        $newId = (int) $pdo->lastInsertId();

        AuditLogger::log($pdo, (int) $admin['id'], 'creation', 'utilisateur', $newId, "Création du compte {$identifiant} ({$role})");

        Helpers::ok([
            'id' => $newId,
            'identifiant' => $identifiant,
            'nom_complet' => $nomComplet,
            'role' => $role,
            'created_at' => $now,
        ], 'Compte utilisateur créé avec succès.', 201);
    }

    public static function destroy(PDO $pdo, array $admin, int $id): never
    {
        if ($id === (int) $admin['id']) {
            Helpers::error('Vous ne pouvez pas supprimer votre propre compte.', 400);
        }

        $stmt = $pdo->prepare('SELECT id, identifiant FROM utilisateurs WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $target = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$target) {
            Helpers::error('Utilisateur introuvable.', 404);
        }

        $pdo->prepare('DELETE FROM utilisateurs WHERE id = :id')->execute([':id' => $id]);
        AuditLogger::log($pdo, (int) $admin['id'], 'suppression', 'utilisateur', $id, "Suppression du compte {$target['identifiant']}");

        Helpers::ok(null, 'Compte utilisateur supprimé.');
    }
}
