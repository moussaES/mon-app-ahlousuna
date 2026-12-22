<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class CotisationsController
{
    public static function store(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $collecteId = Helpers::cleanInt($body['collecte_id'] ?? 0);
        $membreId = Helpers::cleanInt($body['membre_id'] ?? 0);
        $montant = Helpers::cleanInt($body['montant_fcfa'] ?? 0);
        $mode = Helpers::normalizeModePaiement($body['mode_paiement'] ?? '');
        $ref = trim((string) ($body['reference_transaction'] ?? ''));
        $dateV = Helpers::cleanDate($body['date_versement'] ?? null, true);
        $heureV = trim((string) ($body['heure_versement'] ?? date('H:i:s')));
        if (strlen($heureV) === 5) {
            $heureV .= ':00';
        }
        $note = trim((string) ($body['note'] ?? ''));

        if ($collecteId <= 0 || $membreId <= 0) {
            Helpers::error('Veuillez sélectionner une collecte et un membre.', 422);
        }
        if ($montant <= 0) {
            Helpers::error('Le montant en FCFA doit être supérieur à zéro.', 422);
        }
        if ($mode === '') {
            Helpers::error('Mode de paiement invalide (Espèces, Wave ou Orange Money).', 422);
        }

        // Vérifier que la collecte est ouverte
        $cStmt = $pdo->prepare('SELECT id, nom, statut FROM collectes WHERE id = :id LIMIT 1');
        $cStmt->execute([':id' => $collecteId]);
        $collecte = $cStmt->fetch(PDO::FETCH_ASSOC);
        if (!$collecte) {
            Helpers::error('Collecte introuvable.', 404);
        }
        if ($collecte['statut'] === 'cloturee') {
            Helpers::error('Cette collecte est clôturée : aucune saisie n’est autorisée.', 409);
        }

        $mStmt = $pdo->prepare('SELECT id, nom_complet FROM membres WHERE id = :id LIMIT 1');
        $mStmt->execute([':id' => $membreId]);
        $membre = $mStmt->fetch(PDO::FETCH_ASSOC);
        if (!$membre) {
            Helpers::error('Membre introuvable.', 404);
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO cotisations (collecte_id, membre_id, montant_fcfa, mode_paiement, reference_transaction, date_versement, heure_versement, note, annulee, created_at, updated_at)
             VALUES (:cid, :mid, :montant, :mode, :ref, :d, :h, :note, 0, :now, :now)'
        );
        $stmt->execute([
            ':cid' => $collecteId,
            ':mid' => $membreId,
            ':montant' => $montant,
            ':mode' => $mode,
            ':ref' => $ref !== '' ? $ref : null,
            ':d' => $dateV,
            ':h' => $heureV,
            ':note' => $note !== '' ? $note : null,
            ':now' => $now,
        ]);
        $id = (int) $pdo->lastInsertId();

        $after = [
            'id' => $id,
            'collecte_id' => $collecteId,
            'membre_id' => $membreId,
            'membre_nom' => $membre['nom_complet'],
            'montant_fcfa' => $montant,
            'mode_paiement' => $mode,
            'mode_label' => Helpers::modePaiementLabel($mode),
            'reference_transaction' => $ref !== '' ? $ref : null,
            'date_versement' => $dateV,
            'heure_versement' => substr($heureV, 0, 5),
            'note' => $note !== '' ? $note : null,
            'annulee' => false,
        ];

        AuditLogger::log(
            $pdo,
            (int) $user['id'],
            'creation',
            'cotisation',
            $id,
            'Cotisation de ' . Helpers::formatFcfa($montant) . ' FCFA (' . $membre['nom_complet'] . ' · ' . Helpers::modePaiementLabel($mode) . ')',
            null,
            $after
        );

        Helpers::ok(['cotisation' => $after], 'Cotisation enregistrée.', 201);
    }

    public static function update(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare(
            'SELECT c.*, col.statut AS collecte_statut, m.nom_complet AS membre_nom
             FROM cotisations c
             INNER JOIN collectes col ON col.id = c.collecte_id
             INNER JOIN membres m ON m.id = c.membre_id
             WHERE c.id = :id LIMIT 1'
        );
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Cotisation introuvable.', 404);
        }
        if ($before['collecte_statut'] === 'cloturee') {
            Helpers::error('Collecte clôturée : modification impossible tant qu’elle n’est pas rouverte.', 409);
        }
        if ((int) $before['annulee'] === 1) {
            Helpers::error('Impossible de modifier une cotisation annulée.', 409);
        }

        $body = Helpers::getJsonBody();
        $membreId = isset($body['membre_id']) ? Helpers::cleanInt($body['membre_id']) : (int) $before['membre_id'];
        $montant = isset($body['montant_fcfa']) ? Helpers::cleanInt($body['montant_fcfa']) : (int) $before['montant_fcfa'];
        $mode = isset($body['mode_paiement']) ? Helpers::normalizeModePaiement($body['mode_paiement']) : $before['mode_paiement'];
        $ref = array_key_exists('reference_transaction', $body) ? trim((string) $body['reference_transaction']) : (string) ($before['reference_transaction'] ?? '');
        $dateV = isset($body['date_versement']) ? Helpers::cleanDate($body['date_versement'], true) : $before['date_versement'];
        $note = array_key_exists('note', $body) ? trim((string) $body['note']) : (string) ($before['note'] ?? '');

        if ($montant <= 0) {
            Helpers::error('Le montant en FCFA doit être supérieur à zéro.', 422);
        }
        if ($mode === '') {
            Helpers::error('Mode de paiement invalide.', 422);
        }

        $pdo->prepare(
            'UPDATE cotisations SET membre_id = :mid, montant_fcfa = :montant, mode_paiement = :mode, reference_transaction = :ref, date_versement = :d, note = :note, updated_at = :now WHERE id = :id'
        )->execute([
            ':mid' => $membreId,
            ':montant' => $montant,
            ':mode' => $mode,
            ':ref' => $ref !== '' ? $ref : null,
            ':d' => $dateV,
            ':note' => $note !== '' ? $note : null,
            ':now' => date('Y-m-d H:i:s'),
            ':id' => $id,
        ]);

        $after = [
            'id' => $id,
            'membre_id' => $membreId,
            'montant_fcfa' => $montant,
            'mode_paiement' => $mode,
            'reference_transaction' => $ref !== '' ? $ref : null,
            'date_versement' => $dateV,
            'note' => $note !== '' ? $note : null,
        ];
        AuditLogger::log(
            $pdo,
            (int) $user['id'],
            'modification',
            'cotisation',
            $id,
            'Modification cotisation #' . $id . ' (' . $before['membre_nom'] . ' → ' . Helpers::formatFcfa($montant) . ' FCFA)',
            $before,
            $after
        );
        Helpers::ok(['cotisation' => $after], 'Cotisation modifiée.');
    }

    public static function annuler(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare(
            'SELECT c.*, col.statut AS collecte_statut, m.nom_complet AS membre_nom
             FROM cotisations c
             INNER JOIN collectes col ON col.id = c.collecte_id
             INNER JOIN membres m ON m.id = c.membre_id
             WHERE c.id = :id LIMIT 1'
        );
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Cotisation introuvable.', 404);
        }
        if ($before['collecte_statut'] === 'cloturee') {
            Helpers::error('Collecte clôturée : annulation impossible tant qu’elle n’est pas rouverte.', 409);
        }
        if ((int) $before['annulee'] === 1) {
            Helpers::error('Cette cotisation est déjà annulée.', 400);
        }

        $body = Helpers::getJsonBody();
        $motif = trim((string) ($body['motif'] ?? 'Erreur de saisie'));
        $now = date('Y-m-d H:i:s');

        // Jamais de suppression définitive : annulation logique tracée
        $pdo->prepare('UPDATE cotisations SET annulee = 1, motif_annulation = :motif, annulee_at = :now, updated_at = :now WHERE id = :id')
            ->execute([':motif' => $motif, ':now' => $now, ':id' => $id]);

        AuditLogger::log(
            $pdo,
            (int) $user['id'],
            'annulation',
            'cotisation',
            $id,
            'Annulation cotisation de ' . Helpers::formatFcfa($before['montant_fcfa']) . ' FCFA (' . $before['membre_nom'] . ') — ' . $motif,
            $before,
            ['annulee' => true, 'motif_annulation' => $motif, 'annulee_at' => $now]
        );
        Helpers::ok(['id' => $id, 'annulee' => true], 'Cotisation annulée et conservée dans le journal.');
    }
}
