<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class CollectesController
{
    public static function index(PDO $pdo): never
    {
        $rows = $pdo->query(
            "SELECT col.*,
                    COALESCE((SELECT SUM(c.montant_fcfa) FROM cotisations c WHERE c.collecte_id = col.id AND c.annulee = 0), 0) AS total_fcfa,
                    COALESCE((SELECT COUNT(*) FROM cotisations c WHERE c.collecte_id = col.id AND c.annulee = 0), 0) AS nb_cotisations,
                    COALESCE((SELECT COUNT(DISTINCT c.membre_id) FROM cotisations c WHERE c.collecte_id = col.id AND c.annulee = 0), 0) AS nb_membres
             FROM collectes col
             ORDER BY CASE WHEN col.statut = 'ouverte' THEN 0 ELSE 1 END, col.date_debut DESC, col.id DESC"
        )->fetchAll(PDO::FETCH_ASSOC);

        $data = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'nom' => $r['nom'],
            'date_debut' => $r['date_debut'],
            'date_fin' => $r['date_fin'],
            'statut' => $r['statut'],
            'note' => $r['note'],
            'objectif_fcfa' => $r['objectif_fcfa'] !== null ? (int) $r['objectif_fcfa'] : null,
            'cloturee_at' => $r['cloturee_at'],
            'total_fcfa' => (int) $r['total_fcfa'],
            'nb_cotisations' => (int) $r['nb_cotisations'],
            'nb_membres' => (int) $r['nb_membres'],
        ], $rows);

        Helpers::ok(['collectes' => $data]);
    }

    public static function getStatsAndDetails(PDO $pdo, int $id, string $search = '', bool $includeCancelled = false): ?array
    {
        $stmt = $pdo->prepare('SELECT * FROM collectes WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $col = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$col) {
            return null;
        }

        // Totaux et répartition par mode (uniquement cotisations non annulées)
        $modeStmt = $pdo->prepare(
            'SELECT mode_paiement, COUNT(*) AS cnt, COALESCE(SUM(montant_fcfa), 0) AS total
             FROM cotisations
             WHERE collecte_id = :cid AND annulee = 0
             GROUP BY mode_paiement'
        );
        $modeStmt->execute([':cid' => $id]);
        $parMode = [
            'especes' => ['count' => 0, 'montant' => 0],
            'wave' => ['count' => 0, 'montant' => 0],
            'orange_money' => ['count' => 0, 'montant' => 0],
        ];
        foreach ($modeStmt->fetchAll(PDO::FETCH_ASSOC) as $mr) {
            $k = $mr['mode_paiement'];
            if (isset($parMode[$k])) {
                $parMode[$k] = ['count' => (int) $mr['cnt'], 'montant' => (int) $mr['total']];
            }
        }

        $aggStmt = $pdo->prepare(
            'SELECT COUNT(*) AS nb_cotisations,
                    COALESCE(SUM(montant_fcfa), 0) AS total_fcfa,
                    COUNT(DISTINCT membre_id) AS nb_membres_cotisants,
                    COALESCE(AVG(montant_fcfa), 0) AS moyenne_fcfa,
                    COALESCE(MIN(montant_fcfa), 0) AS min_fcfa,
                    COALESCE(MAX(montant_fcfa), 0) AS max_fcfa
             FROM cotisations
             WHERE collecte_id = :cid AND annulee = 0'
        );
        $aggStmt->execute([':cid' => $id]);
        $agg = $aggStmt->fetch(PDO::FETCH_ASSOC);
        $nbActifs = (int) $pdo->query("SELECT COUNT(*) FROM membres WHERE statut = 'actif'")->fetchColumn();

        // Liste des cotisations
        $where = 'WHERE c.collecte_id = :cid';
        $params = [':cid' => $id];
        if (!$includeCancelled) {
            $where .= ' AND c.annulee = 0';
        }
        if ($search !== '') {
            $where .= ' AND (m.nom_complet LIKE :q OR m.telephone LIKE :q OR c.reference_transaction LIKE :q)';
            $params[':q'] = '%' . $search . '%';
        }

        $listStmt = $pdo->prepare(
            "SELECT c.*, m.nom_complet AS membre_nom, m.telephone AS membre_telephone, m.quartier AS membre_quartier
             FROM cotisations c
             INNER JOIN membres m ON m.id = c.membre_id
             {$where}
             ORDER BY c.date_versement DESC, c.id DESC"
        );
        $listStmt->execute($params);
        $cotisations = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'collecte_id' => (int) $r['collecte_id'],
            'membre_id' => (int) $r['membre_id'],
            'membre_nom' => $r['membre_nom'],
            'membre_telephone' => $r['membre_telephone'],
            'membre_quartier' => $r['membre_quartier'],
            'montant_fcfa' => (int) $r['montant_fcfa'],
            'mode_paiement' => $r['mode_paiement'],
            'mode_label' => Helpers::modePaiementLabel($r['mode_paiement']),
            'reference_transaction' => $r['reference_transaction'],
            'date_versement' => $r['date_versement'],
            'heure_versement' => $r['heure_versement'] ? substr($r['heure_versement'], 0, 5) : null,
            'note' => $r['note'],
            'annulee' => (bool) $r['annulee'],
            'motif_annulation' => $r['motif_annulation'],
            'annulee_at' => $r['annulee_at'],
        ], $listStmt->fetchAll(PDO::FETCH_ASSOC));

        // Membres actifs n'ayant pas encore cotisé
        $nonStmt = $pdo->prepare(
            "SELECT m.id, m.nom_complet, m.telephone, m.quartier
             FROM membres m
             WHERE m.statut = 'actif'
               AND m.id NOT IN (
                   SELECT DISTINCT c.membre_id FROM cotisations c WHERE c.collecte_id = :cid AND c.annulee = 0
               )
             ORDER BY m.nom_complet ASC"
        );
        $nonStmt->execute([':cid' => $id]);
        $nonCotisants = array_map(static fn(array $m): array => [
            'id' => (int) $m['id'],
            'nom_complet' => $m['nom_complet'],
            'telephone' => $m['telephone'],
            'quartier' => $m['quartier'],
            'whatsapp_phone' => Helpers::normalizePhoneForWhatsApp($m['telephone']),
        ], $nonStmt->fetchAll(PDO::FETCH_ASSOC));

        return [
            'collecte' => [
                'id' => (int) $col['id'],
                'nom' => $col['nom'],
                'date_debut' => $col['date_debut'],
                'date_fin' => $col['date_fin'],
                'statut' => $col['statut'],
                'note' => $col['note'],
                'objectif_fcfa' => $col['objectif_fcfa'] !== null ? (int) $col['objectif_fcfa'] : null,
                'cloturee_at' => $col['cloturee_at'],
            ],
            'stats' => [
                'total_fcfa' => (int) $agg['total_fcfa'],
                'nb_cotisations' => (int) $agg['nb_cotisations'],
                'nb_membres_cotisants' => (int) $agg['nb_membres_cotisants'],
                'nb_membres_actifs' => $nbActifs,
                'nb_non_cotisants' => count($nonCotisants),
                'moyenne_fcfa' => (int) round((float) $agg['moyenne_fcfa']),
                'min_fcfa' => (int) $agg['min_fcfa'],
                'max_fcfa' => (int) $agg['max_fcfa'],
                'par_mode' => $parMode,
            ],
            'cotisations' => $cotisations,
            'non_cotisants' => $nonCotisants,
        ];
    }

    public static function show(PDO $pdo, int $id): never
    {
        $q = trim((string) ($_GET['q'] ?? ''));
        $includeCancelled = !empty($_GET['include_cancelled']) && $_GET['include_cancelled'] !== '0';
        $data = self::getStatsAndDetails($pdo, $id, $q, $includeCancelled);
        if (!$data) {
            Helpers::error('Collecte introuvable.', 404);
        }
        Helpers::ok($data);
    }

    public static function store(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $nom = trim((string) ($body['nom'] ?? ''));
        $dateDebut = Helpers::cleanDate($body['date_debut'] ?? null, true);
        $dateFin = Helpers::cleanDate($body['date_fin'] ?? null, true);
        $note = trim((string) ($body['note'] ?? ''));
        $obj = isset($body['objectif_fcfa']) && $body['objectif_fcfa'] !== '' && $body['objectif_fcfa'] !== null
            ? max(0, Helpers::cleanInt($body['objectif_fcfa']))
            : null;

        if ($nom === '') {
            Helpers::error('Le nom de la collecte est obligatoire.', 422);
        }
        if ($dateFin < $dateDebut) {
            Helpers::error('La date de fin doit être postérieure ou égale à la date de début.', 422);
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO collectes (nom, date_debut, date_fin, statut, note, objectif_fcfa, created_at, updated_at)
             VALUES (:nom, :d1, :d2, :statut, :note, :obj, :now, :now)'
        );
        $stmt->execute([
            ':nom' => $nom,
            ':d1' => $dateDebut,
            ':d2' => $dateFin,
            ':statut' => 'ouverte',
            ':note' => $note !== '' ? $note : null,
            ':obj' => $obj,
            ':now' => $now,
        ]);
        $id = (int) $pdo->lastInsertId();

        $after = ['id' => $id, 'nom' => $nom, 'date_debut' => $dateDebut, 'date_fin' => $dateFin, 'statut' => 'ouverte', 'note' => $note, 'objectif_fcfa' => $obj];
        AuditLogger::log($pdo, (int) $user['id'], 'creation', 'collecte', $id, "Création de la collecte {$nom}", null, $after);

        Helpers::ok(['collecte' => $after], 'Collecte créée avec succès.', 201);
    }

    public static function update(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM collectes WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Collecte introuvable.', 404);
        }

        $body = Helpers::getJsonBody();
        $nom = isset($body['nom']) ? trim((string) $body['nom']) : $before['nom'];
        $dateDebut = isset($body['date_debut']) ? Helpers::cleanDate($body['date_debut'], true) : $before['date_debut'];
        $dateFin = isset($body['date_fin']) ? Helpers::cleanDate($body['date_fin'], true) : $before['date_fin'];
        $note = array_key_exists('note', $body) ? trim((string) $body['note']) : (string) ($before['note'] ?? '');
        $obj = array_key_exists('objectif_fcfa', $body)
            ? ($body['objectif_fcfa'] !== '' && $body['objectif_fcfa'] !== null ? max(0, Helpers::cleanInt($body['objectif_fcfa'])) : null)
            : $before['objectif_fcfa'];

        if ($nom === '') {
            Helpers::error('Le nom de la collecte est obligatoire.', 422);
        }

        $pdo->prepare(
            'UPDATE collectes SET nom = :nom, date_debut = :d1, date_fin = :d2, note = :note, objectif_fcfa = :obj, updated_at = :now WHERE id = :id'
        )->execute([
            ':nom' => $nom,
            ':d1' => $dateDebut,
            ':d2' => $dateFin,
            ':note' => $note !== '' ? $note : null,
            ':obj' => $obj,
            ':now' => date('Y-m-d H:i:s'),
            ':id' => $id,
        ]);

        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'collecte', $id, "Modification de la collecte {$nom}", $before, [
            'nom' => $nom, 'date_debut' => $dateDebut, 'date_fin' => $dateFin, 'note' => $note, 'objectif_fcfa' => $obj,
        ]);
        Helpers::ok(['id' => $id], 'Collecte mise à jour.');
    }

    public static function cloturer(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM collectes WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $col = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$col) {
            Helpers::error('Collecte introuvable.', 404);
        }
        if ($col['statut'] === 'cloturee') {
            Helpers::error('Cette collecte est déjà clôturée.', 400);
        }

        $now = date('Y-m-d H:i:s');
        $pdo->prepare("UPDATE collectes SET statut = 'cloturee', cloturee_at = :now, updated_at = :now WHERE id = :id")
            ->execute([':now' => $now, ':id' => $id]);

        AuditLogger::log($pdo, (int) $user['id'], 'cloture', 'collecte', $id, "Clôture de la collecte {$col['nom']}", ['statut' => 'ouverte'], ['statut' => 'cloturee', 'cloturee_at' => $now]);
        Helpers::ok(['id' => $id, 'statut' => 'cloturee', 'cloturee_at' => $now], 'Collecte clôturée. Le rapport de clôture est prêt.');
    }

    public static function reouvrir(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM collectes WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $col = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$col) {
            Helpers::error('Collecte introuvable.', 404);
        }
        if ($col['statut'] === 'ouverte') {
            Helpers::error('Cette collecte est déjà ouverte.', 400);
        }

        $now = date('Y-m-d H:i:s');
        $pdo->prepare("UPDATE collectes SET statut = 'ouverte', cloturee_at = NULL, updated_at = :now WHERE id = :id")
            ->execute([':now' => $now, ':id' => $id]);

        AuditLogger::log($pdo, (int) $user['id'], 'reouverture', 'collecte', $id, "Réouverture de la collecte {$col['nom']}", ['statut' => 'cloturee'], ['statut' => 'ouverte']);
        Helpers::ok(['id' => $id, 'statut' => 'ouverte'], 'Collecte rouverte.');
    }

    public static function destroy(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM collectes WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $col = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$col) {
            Helpers::error('Collecte introuvable.', 404);
        }

        $pdo->beginTransaction();
        try {
            $pdo->prepare('DELETE FROM cotisations WHERE collecte_id = :id')->execute([':id' => $id]);
            $pdo->prepare('DELETE FROM collectes WHERE id = :id')->execute([':id' => $id]);
            $pdo->commit();
        } catch (\Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }

        AuditLogger::log($pdo, (int) $user['id'], 'suppression', 'collecte', $id, "Suppression de la collecte {$col['nom']}");
        Helpers::ok(null, 'Collecte supprimée.');
    }
}
