<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\Database;
use AhlouSuna\Helpers;
use PDO;

final class DashboardController
{
    public static function index(PDO $pdo): never
    {
        // Collecte en cours (priorité aux ouvertes les plus récentes)
        $collecte = $pdo->query(
            "SELECT * FROM collectes ORDER BY CASE WHEN statut = 'ouverte' THEN 0 ELSE 1 END, id DESC LIMIT 1"
        )->fetch(PDO::FETCH_ASSOC);

        $collecteStats = null;
        $derniersVersements = [];
        if ($collecte) {
            $cid = (int) $collecte['id'];
            $agg = $pdo->prepare(
                'SELECT COUNT(*) AS nb_cotisations,
                        COALESCE(SUM(montant_fcfa), 0) AS total_fcfa,
                        COUNT(DISTINCT membre_id) AS nb_membres
                 FROM cotisations WHERE collecte_id = :cid AND annulee = 0'
            );
            $agg->execute([':cid' => $cid]);
            $row = $agg->fetch(PDO::FETCH_ASSOC);
            $collecteStats = [
                'id' => $cid,
                'nom' => $collecte['nom'],
                'date_debut' => $collecte['date_debut'],
                'date_fin' => $collecte['date_fin'],
                'statut' => $collecte['statut'],
                'objectif_fcfa' => $collecte['objectif_fcfa'] !== null ? (int) $collecte['objectif_fcfa'] : null,
                'total_fcfa' => (int) $row['total_fcfa'],
                'nb_cotisations' => (int) $row['nb_cotisations'],
                'nb_membres' => (int) $row['nb_membres'],
            ];

            $latestStmt = $pdo->prepare(
                'SELECT c.id, c.collecte_id, c.membre_id, m.nom_complet AS membre_nom,
                        c.montant_fcfa, c.mode_paiement, c.reference_transaction,
                        c.date_versement, c.heure_versement, c.created_at
                 FROM cotisations c
                 INNER JOIN membres m ON m.id = c.membre_id
                 WHERE c.collecte_id = :cid AND c.annulee = 0
                 ORDER BY c.date_versement DESC, c.id DESC
                 LIMIT 6'
            );
            $latestStmt->execute([':cid' => $cid]);
            foreach ($latestStmt->fetchAll(PDO::FETCH_ASSOC) as $v) {
                $derniersVersements[] = [
                    'id' => (int) $v['id'],
                    'type' => 'cotisation',
                    'collecte_id' => (int) $v['collecte_id'],
                    'nom' => $v['membre_nom'],
                    'montant_fcfa' => (int) $v['montant_fcfa'],
                    'mode_paiement' => $v['mode_paiement'],
                    'mode_label' => Helpers::modePaiementLabel($v['mode_paiement']),
                    'date' => $v['date_versement'],
                    'heure' => $v['heure_versement'] ? substr($v['heure_versement'], 0, 5) : substr((string) $v['created_at'], 11, 5),
                ];
            }
        }

        // Événement en cours (priorité aux ouverts les plus récents)
        $evt = $pdo->query(
            "SELECT * FROM evenements ORDER BY CASE WHEN statut = 'ouvert' THEN 0 ELSE 1 END, id DESC LIMIT 1"
        )->fetch(PDO::FETCH_ASSOC);

        $evenementStats = null;
        if ($evt) {
            $eid = (int) $evt['id'];
            $aggEvt = $pdo->prepare(
                "SELECT
                    COUNT(CASE WHEN annule = 0 THEN 1 END) AS nb_soutiens,
                    COUNT(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN 1 END) AS nb_argent,
                    COUNT(CASE WHEN annule = 0 AND type_soutien = 'nature' THEN 1 END) AS nb_nature,
                    COALESCE(SUM(CASE WHEN annule = 0 AND type_soutien = 'argent' THEN montant_fcfa ELSE 0 END), 0) AS total_argent_fcfa
                 FROM soutiens WHERE evenement_id = :eid"
            );
            $aggEvt->execute([':eid' => $eid]);
            $re = $aggEvt->fetch(PDO::FETCH_ASSOC);
            $evenementStats = [
                'id' => $eid,
                'nom' => $evt['nom'],
                'date_evenement' => $evt['date_evenement'],
                'lieu' => $evt['lieu'],
                'statut' => $evt['statut'],
                'total_argent_fcfa' => (int) $re['total_argent_fcfa'],
                'nb_soutiens' => (int) $re['nb_soutiens'],
                'nb_argent' => (int) $re['nb_argent'],
                'nb_nature' => (int) $re['nb_nature'],
            ];
        }

        $nbMembresActifs = (int) $pdo->query("SELECT COUNT(*) FROM membres WHERE statut = 'actif'")->fetchColumn();
        $nbCollectesOuvertes = (int) $pdo->query("SELECT COUNT(*) FROM collectes WHERE statut = 'ouverte'")->fetchColumn();
        $nbEvenementsOuverts = (int) $pdo->query("SELECT COUNT(*) FROM evenements WHERE statut = 'ouvert'")->fetchColumn();

        Helpers::ok([
            'collecte_en_cours' => $collecteStats,
            'evenement_en_cours' => $evenementStats,
            'derniers_versements' => $derniersVersements,
            'compteurs' => [
                'membres_actifs' => $nbMembresActifs,
                'collectes_ouvertes' => $nbCollectesOuvertes,
                'evenements_ouverts' => $nbEvenementsOuverts,
            ],
            'settings' => Database::getSettings($pdo),
            'db_driver' => Database::getDriver(),
        ]);
    }
}
