<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class MembresController
{
    public static function index(PDO $pdo): never
    {
        $q = trim((string) ($_GET['q'] ?? ''));
        $statut = trim((string) ($_GET['statut'] ?? 'actif'));
        $type = trim((string) ($_GET['type'] ?? ''));

        $where = [];
        $params = [];
        if (in_array($statut, ['actif', 'archive'], true)) {
            $where[] = 'm.statut = :statut';
            $params[':statut'] = $statut;
        }
        if (in_array($type, ['bureau', 'simple'], true)) {
            $where[] = 'm.type_membre = :type';
            $params[':type'] = $type;
        }
        if ($q !== '') {
            $where[] = '(m.nom_complet LIKE :q OR m.telephone LIKE :q OR m.quartier LIKE :q)';
            $params[':q'] = '%' . $q . '%';
        }
        $sqlWhere = $where ? 'WHERE ' . implode(' AND ', $where) : '';

        $sql = "SELECT m.*,
                       COALESCE((SELECT SUM(c.montant_fcfa) FROM cotisations c WHERE c.membre_id = m.id AND c.annulee = 0), 0) AS total_cotise_fcfa,
                       COALESCE((SELECT COUNT(*) FROM cotisations c WHERE c.membre_id = m.id AND c.annulee = 0), 0) AS nb_cotisations
                FROM membres m
                {$sqlWhere}
                ORDER BY CASE WHEN m.type_membre = 'bureau' THEN 0 ELSE 1 END, m.nom_complet ASC";

        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'nom_complet' => $r['nom_complet'],
            'telephone' => $r['telephone'],
            'quartier' => $r['quartier'],
            'type_membre' => ($r['type_membre'] ?? 'simple') === 'bureau' ? 'bureau' : 'simple',
            'role_bureau' => $r['role_bureau'] ?? null,
            'date_inscription' => $r['date_inscription'],
            'statut' => $r['statut'],
            'total_cotise_fcfa' => (int) $r['total_cotise_fcfa'],
            'nb_cotisations' => (int) $r['nb_cotisations'],
            'whatsapp_phone' => Helpers::normalizePhoneForWhatsApp($r['telephone']),
        ], $stmt->fetchAll(PDO::FETCH_ASSOC));

        $counts = $pdo->query(
            "SELECT
                COUNT(CASE WHEN statut = 'actif' THEN 1 END) AS actifs,
                COUNT(CASE WHEN statut = 'archive' THEN 1 END) AS archives,
                COUNT(CASE WHEN statut = 'actif' AND type_membre = 'bureau' THEN 1 END) AS bureau,
                COUNT(CASE WHEN statut = 'actif' AND type_membre = 'simple' THEN 1 END) AS simple
             FROM membres"
        )->fetch(PDO::FETCH_ASSOC);

        Helpers::ok([
            'membres' => $rows,
            'counts' => [
                'actifs' => (int) $counts['actifs'],
                'archives' => (int) $counts['archives'],
                'bureau' => (int) $counts['bureau'],
                'simple' => (int) $counts['simple'],
            ],
        ]);
    }

    public static function show(PDO $pdo, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM membres WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $m = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$m) {
            Helpers::error('Membre introuvable.', 404);
        }

        $histStmt = $pdo->prepare(
            'SELECT c.*, col.nom AS collecte_nom
             FROM cotisations c
             INNER JOIN collectes col ON col.id = c.collecte_id
             WHERE c.membre_id = :id
             ORDER BY c.date_versement DESC, c.id DESC'
        );
        $histStmt->execute([':id' => $id]);
        $historique = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'collecte_id' => (int) $r['collecte_id'],
            'collecte_nom' => $r['collecte_nom'],
            'montant_fcfa' => (int) $r['montant_fcfa'],
            'mode_paiement' => $r['mode_paiement'],
            'mode_label' => Helpers::modePaiementLabel($r['mode_paiement']),
            'reference_transaction' => $r['reference_transaction'],
            'date_versement' => $r['date_versement'],
            'annulee' => (bool) $r['annulee'],
            'motif_annulation' => $r['motif_annulation'],
        ], $histStmt->fetchAll(PDO::FETCH_ASSOC));

        Helpers::ok([
            'membre' => [
                'id' => (int) $m['id'],
                'nom_complet' => $m['nom_complet'],
                'telephone' => $m['telephone'],
                'quartier' => $m['quartier'],
                'date_inscription' => $m['date_inscription'],
                'statut' => $m['statut'],
                'whatsapp_phone' => Helpers::normalizePhoneForWhatsApp($m['telephone']),
            ],
            'cotisations' => $historique,
        ]);
    }

    public static function store(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $nom = trim((string) ($body['nom_complet'] ?? ''));
        $tel = trim((string) ($body['telephone'] ?? ''));
        $quartier = trim((string) ($body['quartier'] ?? ''));
        $type = ($body['type_membre'] ?? 'simple') === 'bureau' ? 'bureau' : 'simple';
        $roleBureau = $type === 'bureau' ? (trim((string) ($body['role_bureau'] ?? '')) ?: null) : null;
        $dateInscr = Helpers::cleanDate($body['date_inscription'] ?? null, true);

        if ($nom === '') {
            Helpers::error('Le nom complet du membre est obligatoire.', 422);
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO membres (nom_complet, telephone, quartier, type_membre, role_bureau, date_inscription, statut, created_at, updated_at)
             VALUES (:nom, :tel, :quartier, :type, :role_bureau, :d, :statut, :now, :now)'
        );
        $stmt->execute([
            ':nom' => $nom,
            ':tel' => $tel,
            ':quartier' => $quartier,
            ':type' => $type,
            ':role_bureau' => $roleBureau,
            ':d' => $dateInscr,
            ':statut' => 'actif',
            ':now' => $now,
        ]);
        $id = (int) $pdo->lastInsertId();

        $after = ['id' => $id, 'nom_complet' => $nom, 'telephone' => $tel, 'quartier' => $quartier, 'type_membre' => $type, 'role_bureau' => $roleBureau, 'date_inscription' => $dateInscr, 'statut' => 'actif'];
        $typeLabel = $type === 'bureau' ? ('membre du bureau' . ($roleBureau ? " ({$roleBureau})" : '')) : 'membre simple';
        AuditLogger::log($pdo, (int) $user['id'], 'creation', 'membre', $id, "Ajout du {$typeLabel} {$nom}", null, $after);

        Helpers::ok(['membre' => $after], 'Membre ajouté avec succès.', 201);
    }

    public static function update(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM membres WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Membre introuvable.', 404);
        }

        $body = Helpers::getJsonBody();
        $nom = isset($body['nom_complet']) ? trim((string) $body['nom_complet']) : $before['nom_complet'];
        $tel = isset($body['telephone']) ? trim((string) $body['telephone']) : $before['telephone'];
        $quartier = isset($body['quartier']) ? trim((string) $body['quartier']) : $before['quartier'];
        $type = isset($body['type_membre'])
            ? ($body['type_membre'] === 'bureau' ? 'bureau' : 'simple')
            : (($before['type_membre'] ?? 'simple') === 'bureau' ? 'bureau' : 'simple');
        $roleBureau = $type === 'bureau'
            ? (array_key_exists('role_bureau', $body) ? (trim((string) $body['role_bureau']) ?: null) : ($before['role_bureau'] ?? null))
            : null;
        $dateInscr = isset($body['date_inscription']) ? Helpers::cleanDate($body['date_inscription'], true) : $before['date_inscription'];
        $statut = isset($body['statut']) && in_array($body['statut'], ['actif', 'archive'], true) ? $body['statut'] : $before['statut'];

        if ($nom === '') {
            Helpers::error('Le nom complet du membre est obligatoire.', 422);
        }

        $pdo->prepare(
            'UPDATE membres SET nom_complet = :nom, telephone = :tel, quartier = :quartier, type_membre = :type, role_bureau = :role_bureau, date_inscription = :d, statut = :statut, updated_at = :now WHERE id = :id'
        )->execute([
            ':nom' => $nom,
            ':tel' => $tel,
            ':quartier' => $quartier,
            ':type' => $type,
            ':role_bureau' => $roleBureau,
            ':d' => $dateInscr,
            ':statut' => $statut,
            ':now' => date('Y-m-d H:i:s'),
            ':id' => $id,
        ]);

        $after = ['id' => $id, 'nom_complet' => $nom, 'telephone' => $tel, 'quartier' => $quartier, 'type_membre' => $type, 'role_bureau' => $roleBureau, 'date_inscription' => $dateInscr, 'statut' => $statut];
        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'membre', $id, "Modification du membre {$nom}", $before, $after);

        Helpers::ok(['membre' => $after], 'Membre mis à jour.');
    }

    public static function toggleArchive(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM membres WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Membre introuvable.', 404);
        }

        $newStatut = $before['statut'] === 'actif' ? 'archive' : 'actif';
        $pdo->prepare('UPDATE membres SET statut = :s, updated_at = :now WHERE id = :id')
            ->execute([':s' => $newStatut, ':now' => date('Y-m-d H:i:s'), ':id' => $id]);

        $actionLabel = $newStatut === 'archive' ? 'Archivage' : 'Réactivation';
        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'membre', $id, "{$actionLabel} du membre {$before['nom_complet']}", ['statut' => $before['statut']], ['statut' => $newStatut]);

        Helpers::ok(['id' => $id, 'statut' => $newStatut], $actionLabel . ' effectué(e).');
    }
}
