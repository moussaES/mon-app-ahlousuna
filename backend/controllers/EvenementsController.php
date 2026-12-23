<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class EvenementsController
{
    public static function index(PDO $pdo): never
    {
        $rows = $pdo->query(
            "SELECT e.*,
                    COALESCE((SELECT SUM(s.montant_fcfa) FROM soutiens s WHERE s.evenement_id = e.id AND s.annule = 0 AND s.type_soutien = 'argent'), 0) AS total_argent_fcfa,
                    COALESCE((SELECT COUNT(*) FROM soutiens s WHERE s.evenement_id = e.id AND s.annule = 0), 0) AS nb_soutiens,
                    COALESCE((SELECT COUNT(*) FROM soutiens s WHERE s.evenement_id = e.id AND s.annule = 0 AND s.type_soutien = 'argent'), 0) AS nb_argent,
                    COALESCE((SELECT COUNT(*) FROM soutiens s WHERE s.evenement_id = e.id AND s.annule = 0 AND s.type_soutien = 'nature'), 0) AS nb_nature
             FROM evenements e
             ORDER BY CASE WHEN e.statut = 'ouvert' THEN 0 ELSE 1 END, e.date_evenement DESC, e.id DESC"
        )->fetchAll(PDO::FETCH_ASSOC);

        $data = array_map(static fn(array $r): array => [
            'id' => (int) $r['id'],
            'nom' => $r['nom'],
            'date_evenement' => $r['date_evenement'],
            'lieu' => $r['lieu'],
            'statut' => $r['statut'],
            'note' => $r['note'],
            'cloture_at' => $r['cloture_at'],
            'total_argent_fcfa' => (int) $r['total_argent_fcfa'],
            'nb_soutiens' => (int) $r['nb_soutiens'],
            'nb_argent' => (int) $r['nb_argent'],
            'nb_nature' => (int) $r['nb_nature'],
        ], $rows);

        Helpers::ok(['evenements' => $data]);
    }

    public static function getStatsAndDetails(PDO $pdo, int $id, string $search = '', bool $includeCancelled = false): ?array
    {
        $stmt = $pdo->prepare('SELECT * FROM evenements WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $evt = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$evt) {
            return null;
        }

        // Répartition par mode (argent uniquement, non annulé)
        $modeStmt = $pdo->prepare(
            "SELECT mode_paiement, COUNT(*) AS cnt, COALESCE(SUM(montant_fcfa), 0) AS total
             FROM soutiens
             WHERE evenement_id = :eid AND annule = 0 AND type_soutien = 'argent'
             GROUP BY mode_paiement"
        );
        $modeStmt->execute([':eid' => $id]);
        $parMode = [
            'especes' => ['count' => 0, 'montant' => 0],
            'wave' => ['count' => 0, 'montant' => 0],
            'orange_money' => ['count' => 0, 'montant' => 0],
        ];
        foreach ($modeStmt->fetchAll(PDO::FETCH_ASSOC) as $mr) {
            $k = $mr['mode_paiement'];
            if ($k && isset($parMode[$k])) {
                $parMode[$k] = ['count' => (int) $mr['cnt'], 'montant' => (int) $mr['total']];
            }
        }

        $aggStmt = $pdo->prepare(
            "SELECT
                COUNT(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN 1 END) AS nb_argent,
                COUNT(CASE WHEN annule = 0 AND type_soutien = 'nature' THEN 1 END) AS nb_nature,
                COALESCE(SUM(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN montant_fcfa ELSE 0 END), 0) AS total_argent,
                COALESCE(AVG(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN montant_fcfa END), 0) AS moyenne,
                COALESCE(MIN(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN montant_fcfa END), 0) AS min_val,
                COALESCE(MAX(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN montant_fcfa END), 0) AS max_val,
                COALESCE(SUM(CASE WHEN annule = 0 AND type_soutien = 'nature' THEN valeur_estimee_fcfa ELSE 0 END), 0) AS total_nature_estime
             FROM soutiens WHERE evenement_id = :eid"
        );
        $aggStmt->execute([':eid' => $id]);
        $agg = $aggStmt->fetch(PDO::FETCH_ASSOC);

        $where = 'WHERE s.evenement_id = :eid';
        $params = [':eid' => $id];
        if (!$includeCancelled) {
            $where .= ' AND s.annule = 0';
        }
        if ($search !== '') {
            $where .= ' AND (s.nom_donateur LIKE :q OR s.telephone LIKE :q OR s.nature_don LIKE :q OR s.reference_transaction LIKE :q)';
            $params[':q'] = '%' . $search . '%';
        }

        $listStmt = $pdo->prepare(
            "SELECT s.* FROM soutiens s {$where} ORDER BY s.date_soutien DESC, s.id DESC"
        );
        $listStmt->execute($params);
        $argent = [];
        $nature = [];
        foreach ($listStmt->fetchAll(PDO::FETCH_ASSOC) as $r) {
            $item = [
                'id' => (int) $r['id'],
                'evenement_id' => (int) $r['evenement_id'],
                'nom_donateur' => $r['anonyme'] ? 'Anonyme' : $r['nom_donateur'],
                'nom_brut' => $r['nom_donateur'],
                'anonyme' => (bool) $r['anonyme'],
                'est_membre' => (bool) $r['est_membre'],
                'membre_id' => $r['membre_id'] !== null ? (int) $r['membre_id'] : null,
                'telephone' => $r['telephone'],
                'type_soutien' => $r['type_soutien'],
                'montant_fcfa' => $r['montant_fcfa'] !== null ? (int) $r['montant_fcfa'] : null,
                'nature_don' => $r['nature_don'],
                'quantite' => $r['quantite'],
                'valeur_estimee_fcfa' => $r['valeur_estimee_fcfa'] !== null ? (int) $r['valeur_estimee_fcfa'] : null,
                'mode_paiement' => $r['mode_paiement'],
                'mode_label' => $r['mode_paiement'] ? Helpers::modePaiementLabel($r['mode_paiement']) : null,
                'reference_transaction' => $r['reference_transaction'],
                'date_soutien' => $r['date_soutien'],
                'heure_soutien' => $r['heure_soutien'] ? substr($r['heure_soutien'], 0, 5) : null,
                'note' => $r['note'],
                'annule' => (bool) $r['annule'],
                'motif_annulation' => $r['motif_annulation'],
            ];
            if ($r['type_soutien'] === 'nature') {
                $nature[] = $item;
            } else {
                $argent[] = $item;
            }
        }

        return [
            'evenement' => [
                'id' => (int) $evt['id'],
                'nom' => $evt['nom'],
                'date_evenement' => $evt['date_evenement'],
                'lieu' => $evt['lieu'],
                'statut' => $evt['statut'],
                'note' => $evt['note'],
                'cloture_at' => $evt['cloture_at'],
            ],
            'stats' => [
                'total_argent_fcfa' => (int) $agg['total_argent'],
                'nb_soutiens' => (int) $agg['nb_argent'] + (int) $agg['nb_nature'],
                'nb_soutiens_argent' => (int) $agg['nb_argent'],
                'nb_soutiens_nature' => (int) $agg['nb_nature'],
                'total_nature_estime_fcfa' => (int) $agg['total_nature_estime'],
                'moyenne_fcfa' => (int) round((float) $agg['moyenne']),
                'min_fcfa' => (int) $agg['min_val'],
                'max_fcfa' => (int) $agg['max_val'],
                'par_mode' => $parMode,
            ],
            'soutiens_argent' => $argent,
            'soutiens_nature' => $nature,
        ];
    }

    public static function show(PDO $pdo, int $id): never
    {
        $q = trim((string) ($_GET['q'] ?? ''));
        $includeCancelled = !empty($_GET['include_cancelled']) && $_GET['include_cancelled'] !== '0';
        $data = self::getStatsAndDetails($pdo, $id, $q, $includeCancelled);
        if (!$data) {
            Helpers::error('Événement introuvable.', 404);
        }
        Helpers::ok($data);
    }

    public static function store(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $nom = trim((string) ($body['nom'] ?? ''));
        $dateEvt = Helpers::cleanDate($body['date_evenement'] ?? null, true);
        $lieu = trim((string) ($body['lieu'] ?? ''));
        $note = trim((string) ($body['note'] ?? ''));

        if ($nom === '') {
            Helpers::error('Le nom de l’événement est obligatoire.', 422);
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO evenements (nom, date_evenement, lieu, statut, note, created_at, updated_at)
             VALUES (:nom, :d, :lieu, :statut, :note, :now, :now)'
        );
        $stmt->execute([
            ':nom' => $nom,
            ':d' => $dateEvt,
            ':lieu' => $lieu,
            ':statut' => 'ouvert',
            ':note' => $note !== '' ? $note : null,
            ':now' => $now,
        ]);
        $id = (int) $pdo->lastInsertId();

        $after = ['id' => $id, 'nom' => $nom, 'date_evenement' => $dateEvt, 'lieu' => $lieu, 'statut' => 'ouvert', 'note' => $note];
        AuditLogger::log($pdo, (int) $user['id'], 'creation', 'evenement', $id, "Création de l’événement {$nom}", null, $after);

        Helpers::ok(['evenement' => $after], 'Événement créé avec succès.', 201);
    }

    public static function update(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM evenements WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Événement introuvable.', 404);
        }

        $body = Helpers::getJsonBody();
        $nom = isset($body['nom']) ? trim((string) $body['nom']) : $before['nom'];
        $dateEvt = isset($body['date_evenement']) ? Helpers::cleanDate($body['date_evenement'], true) : $before['date_evenement'];
        $lieu = isset($body['lieu']) ? trim((string) $body['lieu']) : $before['lieu'];
        $note = array_key_exists('note', $body) ? trim((string) $body['note']) : (string) ($before['note'] ?? '');

        if ($nom === '') {
            Helpers::error('Le nom de l’événement est obligatoire.', 422);
        }

        $pdo->prepare(
            'UPDATE evenements SET nom = :nom, date_evenement = :d, lieu = :lieu, note = :note, updated_at = :now WHERE id = :id'
        )->execute([
            ':nom' => $nom,
            ':d' => $dateEvt,
            ':lieu' => $lieu,
            ':note' => $note !== '' ? $note : null,
            ':now' => date('Y-m-d H:i:s'),
            ':id' => $id,
        ]);

        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'evenement', $id, "Modification de l’événement {$nom}", $before, [
            'nom' => $nom, 'date_evenement' => $dateEvt, 'lieu' => $lieu, 'note' => $note,
        ]);
        Helpers::ok(['id' => $id], 'Événement mis à jour.');
    }

    public static function cloturer(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM evenements WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $evt = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$evt) {
            Helpers::error('Événement introuvable.', 404);
        }
        if ($evt['statut'] === 'cloture') {
            Helpers::error('Cet événement est déjà clôturé.', 400);
        }

        $now = date('Y-m-d H:i:s');
        $pdo->prepare("UPDATE evenements SET statut = 'cloture', cloture_at = :now, updated_at = :now WHERE id = :id")
            ->execute([':now' => $now, ':id' => $id]);

        AuditLogger::log($pdo, (int) $user['id'], 'cloture', 'evenement', $id, "Clôture de l’événement {$evt['nom']}", ['statut' => 'ouvert'], ['statut' => 'cloture', 'cloture_at' => $now]);
        Helpers::ok(['id' => $id, 'statut' => 'cloture', 'cloture_at' => $now], 'Événement clôturé.');
    }

    public static function reouvrir(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM evenements WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $evt = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$evt) {
            Helpers::error('Événement introuvable.', 404);
        }
        if ($evt['statut'] === 'ouvert') {
            Helpers::error('Cet événement est déjà ouvert.', 400);
        }

        $now = date('Y-m-d H:i:s');
        $pdo->prepare("UPDATE evenements SET statut = 'ouvert', cloture_at = NULL, updated_at = :now WHERE id = :id")
            ->execute([':now' => $now, ':id' => $id]);

        AuditLogger::log($pdo, (int) $user['id'], 'reouverture', 'evenement', $id, "Réouverture de l’événement {$evt['nom']}", ['statut' => 'cloture'], ['statut' => 'ouvert']);
        Helpers::ok(['id' => $id, 'statut' => 'ouvert'], 'Événement rouvert.');
    }

    public static function destroy(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare('SELECT * FROM evenements WHERE id = :id LIMIT 1');
        $stmt->execute([':id' => $id]);
        $evt = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$evt) {
            Helpers::error('Événement introuvable.', 404);
        }

        $pdo->beginTransaction();
        try {
            $pdo->prepare('DELETE FROM soutiens WHERE evenement_id = :id')->execute([':id' => $id]);
            $pdo->prepare('DELETE FROM evenements WHERE id = :id')->execute([':id' => $id]);
            $pdo->commit();
        } catch (\Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }

        AuditLogger::log($pdo, (int) $user['id'], 'suppression', 'evenement', $id, "Suppression de l’événement {$evt['nom']}");
        Helpers::ok(null, 'Événement supprimé.');
    }
}
