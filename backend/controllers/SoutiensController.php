<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\AuditLogger;
use AhlouSuna\Helpers;
use PDO;

final class SoutiensController
{
    public static function store(PDO $pdo, array $user): never
    {
        $body = Helpers::getJsonBody();
        $evenementId = Helpers::cleanInt($body['evenement_id'] ?? 0);
        $type = strtolower(trim((string) ($body['type_soutien'] ?? 'argent')));
        if (!in_array($type, ['argent', 'nature'], true)) {
            $type = 'argent';
        }
        $anonyme = !empty($body['anonyme']) ? 1 : 0;
        $estMembre = !empty($body['est_membre']) ? 1 : 0;
        $membreId = !empty($body['membre_id']) ? Helpers::cleanInt($body['membre_id']) : null;
        $nomDonateur = $anonyme ? '' : trim((string) ($body['nom_donateur'] ?? ''));
        $telephone = trim((string) ($body['telephone'] ?? ''));
        $dateS = Helpers::cleanDate($body['date_soutien'] ?? null, true);
        $heureS = trim((string) ($body['heure_soutien'] ?? date('H:i:s')));
        if (strlen($heureS) === 5) {
            $heureS .= ':00';
        }
        $note = trim((string) ($body['note'] ?? ''));

        if ($evenementId <= 0) {
            Helpers::error('Veuillez sélectionner un événement.', 422);
        }

        $eStmt = $pdo->prepare('SELECT id, nom, statut FROM evenements WHERE id = :id LIMIT 1');
        $eStmt->execute([':id' => $evenementId]);
        $evt = $eStmt->fetch(PDO::FETCH_ASSOC);
        if (!$evt) {
            Helpers::error('Événement introuvable.', 404);
        }
        if ($evt['statut'] === 'cloture') {
            Helpers::error('Cet événement est clôturé : aucune saisie n’est autorisée.', 409);
        }

        if ($membreId !== null && $membreId > 0) {
            $mStmt = $pdo->prepare('SELECT id, nom_complet, telephone FROM membres WHERE id = :id LIMIT 1');
            $mStmt->execute([':id' => $membreId]);
            $m = $mStmt->fetch(PDO::FETCH_ASSOC);
            if ($m) {
                $estMembre = 1;
                if (!$anonyme && $nomDonateur === '') {
                    $nomDonateur = $m['nom_complet'];
                }
                if ($telephone === '') {
                    $telephone = $m['telephone'];
                }
            }
        } else {
            $membreId = null;
        }

        if (!$anonyme && $nomDonateur === '') {
            Helpers::error('Renseignez le nom du donateur ou cochez « Donateur anonyme ».', 422);
        }

        $montant = null;
        $mode = null;
        $ref = null;
        $natureDon = null;
        $quantite = null;
        $valeurEstimee = null;

        if ($type === 'argent') {
            $montant = Helpers::cleanInt($body['montant_fcfa'] ?? 0);
            $mode = Helpers::normalizeModePaiement($body['mode_paiement'] ?? '');
            $ref = trim((string) ($body['reference_transaction'] ?? '')) ?: null;
            if ($montant <= 0) {
                Helpers::error('Le montant en FCFA doit être supérieur à zéro.', 422);
            }
            if ($mode === '') {
                Helpers::error('Mode de paiement invalide (Espèces, Wave ou Orange Money).', 422);
            }
        } else {
            $natureDon = trim((string) ($body['nature_don'] ?? ''));
            $quantite = trim((string) ($body['quantite'] ?? ''));
            if ($natureDon === '') {
                Helpers::error('Veuillez décrire la nature du don (ex: riz, mouton, chaises).', 422);
            }
            if (isset($body['valeur_estimee_fcfa']) && $body['valeur_estimee_fcfa'] !== '' && $body['valeur_estimee_fcfa'] !== null) {
                $val = Helpers::cleanInt($body['valeur_estimee_fcfa']);
                $valeurEstimee = $val > 0 ? $val : null;
            }
        }

        $now = date('Y-m-d H:i:s');
        $stmt = $pdo->prepare(
            'INSERT INTO soutiens (evenement_id, nom_donateur, anonyme, est_membre, membre_id, telephone, type_soutien, montant_fcfa, nature_don, quantite, valeur_estimee_fcfa, mode_paiement, reference_transaction, date_soutien, heure_soutien, note, annule, created_at, updated_at)
             VALUES (:eid, :nom, :anon, :est_m, :mid, :tel, :type, :montant, :nature, :qte, :val_est, :mode, :ref, :d, :h, :note, 0, :now, :now)'
        );
        $stmt->execute([
            ':eid' => $evenementId,
            ':nom' => $nomDonateur,
            ':anon' => $anonyme,
            ':est_m' => $estMembre,
            ':mid' => $membreId,
            ':tel' => $telephone !== '' ? $telephone : null,
            ':type' => $type,
            ':montant' => $montant,
            ':nature' => $natureDon,
            ':qte' => $quantite !== '' ? $quantite : null,
            ':val_est' => $valeurEstimee,
            ':mode' => $mode,
            ':ref' => $ref,
            ':d' => $dateS,
            ':h' => $heureS,
            ':note' => $note !== '' ? $note : null,
            ':now' => $now,
        ]);
        $id = (int) $pdo->lastInsertId();

        $donateurDisplay = $anonyme ? 'Anonyme' : $nomDonateur;
        $resume = $type === 'argent'
            ? 'Soutien argent de ' . Helpers::formatFcfa($montant) . " FCFA ({$donateurDisplay})"
            : "Don en nature : {$natureDon} ({$quantite}) — {$donateurDisplay}";

        $after = [
            'id' => $id, 'evenement_id' => $evenementId, 'nom_donateur' => $donateurDisplay,
            'anonyme' => (bool) $anonyme, 'est_membre' => (bool) $estMembre,
            'type_soutien' => $type, 'montant_fcfa' => $montant,
            'nature_don' => $natureDon, 'quantite' => $quantite, 'valeur_estimee_fcfa' => $valeurEstimee,
            'mode_paiement' => $mode, 'reference_transaction' => $ref, 'date_soutien' => $dateS,
        ];
        AuditLogger::log($pdo, (int) $user['id'], 'creation', 'soutien', $id, $resume, null, $after);

        Helpers::ok(['soutien' => $after], 'Soutien enregistré.', 201);
    }

    public static function update(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare(
            'SELECT s.*, e.statut AS evt_statut FROM soutiens s INNER JOIN evenements e ON e.id = s.evenement_id WHERE s.id = :id LIMIT 1'
        );
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Soutien introuvable.', 404);
        }
        if ($before['evt_statut'] === 'cloture') {
            Helpers::error('Événement clôturé : modification impossible.', 409);
        }
        if ((int) $before['annule'] === 1) {
            Helpers::error('Impossible de modifier un soutien annulé.', 409);
        }

        $body = Helpers::getJsonBody();
        $anonyme = array_key_exists('anonyme', $body) ? (!empty($body['anonyme']) ? 1 : 0) : (int) $before['anonyme'];
        $estMembre = array_key_exists('est_membre', $body) ? (!empty($body['est_membre']) ? 1 : 0) : (int) $before['est_membre'];
        $nom = $anonyme ? '' : (isset($body['nom_donateur']) ? trim((string) $body['nom_donateur']) : $before['nom_donateur']);
        $tel = array_key_exists('telephone', $body) ? trim((string) $body['telephone']) : (string) ($before['telephone'] ?? '');
        $dateS = isset($body['date_soutien']) ? Helpers::cleanDate($body['date_soutien'], true) : $before['date_soutien'];
        $type = $before['type_soutien'];

        $montant = $before['montant_fcfa'];
        $mode = $before['mode_paiement'];
        $ref = $before['reference_transaction'];
        $nature = $before['nature_don'];
        $qte = $before['quantite'];
        $valEst = $before['valeur_estimee_fcfa'];

        if ($type === 'argent') {
            if (isset($body['montant_fcfa'])) $montant = Helpers::cleanInt($body['montant_fcfa']);
            if (isset($body['mode_paiement'])) $mode = Helpers::normalizeModePaiement($body['mode_paiement']);
            if (array_key_exists('reference_transaction', $body)) $ref = trim((string) $body['reference_transaction']) ?: null;
            if ((int) $montant <= 0 || !$mode) {
                Helpers::error('Montant ou mode de paiement invalide.', 422);
            }
        } else {
            if (isset($body['nature_don'])) $nature = trim((string) $body['nature_don']);
            if (array_key_exists('quantite', $body)) $qte = trim((string) $body['quantite']);
            if (array_key_exists('valeur_estimee_fcfa', $body)) {
                $val = Helpers::cleanInt($body['valeur_estimee_fcfa']);
                $valEst = $val > 0 ? $val : null;
            }
            if (trim((string) $nature) === '') {
                Helpers::error('La nature du don est obligatoire.', 422);
            }
        }

        $pdo->prepare(
            'UPDATE soutiens SET nom_donateur = :nom, anonyme = :anon, est_membre = :est_m, telephone = :tel,
             montant_fcfa = :montant, mode_paiement = :mode, reference_transaction = :ref,
             nature_don = :nature, quantite = :qte, valeur_estimee_fcfa = :val_est,
             date_soutien = :d, updated_at = :now WHERE id = :id'
        )->execute([
            ':nom' => $nom, ':anon' => $anonyme, ':est_m' => $estMembre,
            ':tel' => $tel !== '' ? $tel : null,
            ':montant' => $montant, ':mode' => $mode, ':ref' => $ref,
            ':nature' => $nature, ':qte' => $qte, ':val_est' => $valEst,
            ':d' => $dateS, ':now' => date('Y-m-d H:i:s'), ':id' => $id,
        ]);

        AuditLogger::log($pdo, (int) $user['id'], 'modification', 'soutien', $id, "Modification du soutien #{$id}", $before, $body);
        Helpers::ok(['id' => $id], 'Soutien mis à jour.');
    }

    public static function annuler(PDO $pdo, array $user, int $id): never
    {
        $stmt = $pdo->prepare(
            'SELECT s.*, e.statut AS evt_statut FROM soutiens s INNER JOIN evenements e ON e.id = s.evenement_id WHERE s.id = :id LIMIT 1'
        );
        $stmt->execute([':id' => $id]);
        $before = $stmt->fetch(PDO::FETCH_ASSOC);
        if (!$before) {
            Helpers::error('Soutien introuvable.', 404);
        }
        if ($before['evt_statut'] === 'cloture') {
            Helpers::error('Événement clôturé : annulation impossible.', 409);
        }
        if ((int) $before['annule'] === 1) {
            Helpers::error('Ce soutien est déjà annulé.', 400);
        }

        $body = Helpers::getJsonBody();
        $motif = trim((string) ($body['motif'] ?? 'Erreur de saisie'));
        $now = date('Y-m-d H:i:s');

        $pdo->prepare('UPDATE soutiens SET annule = 1, motif_annulation = :motif, annule_at = :now, updated_at = :now WHERE id = :id')
            ->execute([':motif' => $motif, ':now' => $now, ':id' => $id]);

        AuditLogger::log($pdo, (int) $user['id'], 'annulation', 'soutien', $id, "Annulation du soutien #{$id} — {$motif}", $before, ['annule' => true, 'motif_annulation' => $motif]);
        Helpers::ok(['id' => $id, 'annule' => true], 'Soutien annulé et conservé dans le journal.');
    }
}
