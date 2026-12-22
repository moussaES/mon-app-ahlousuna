<?php
declare(strict_types=1);

namespace AhlouSuna\Controllers;

use AhlouSuna\Database;
use AhlouSuna\Helpers;
use AhlouSuna\PdfGenerator;
use PDO;

final class ReportsController
{
    public static function ficheCollecte(PDO $pdo, int $collecteId): never
    {
        $details = CollectesController::getStatsAndDetails($pdo, $collecteId, '', false);
        if (!$details) {
            Helpers::error('Collecte introuvable.', 404);
        }
        $settings = Database::getSettings($pdo);
        $html = PdfGenerator::buildFicheCollecteHtml(
            $details['collecte'],
            $details['cotisations'],
            $details['stats']['total_fcfa'],
            $settings
        );
        $slug = preg_replace('/[^a-zA-Z0-9_-]+/', '_', $details['collecte']['nom']);
        PdfGenerator::outputPdfOrHtml($html, "fiche_cotisations_{$slug}.pdf", !empty($_GET['html']));
    }

    public static function rapportCollecte(PDO $pdo, int $collecteId): never
    {
        $details = CollectesController::getStatsAndDetails($pdo, $collecteId, '', false);
        if (!$details) {
            Helpers::error('Collecte introuvable.', 404);
        }
        // Trier les cotisations par date croissante pour le rapport de clôture
        $rows = $details['cotisations'];
        usort($rows, static fn(array $a, array $b): int => strcmp($a['date_versement'], $b['date_versement']) ?: ($a['id'] <=> $b['id']));

        $settings = Database::getSettings($pdo);
        $html = PdfGenerator::buildRapportCollecteHtml(
            $details['collecte'],
            $details['stats'],
            $details['non_cotisants'],
            $rows,
            $settings
        );
        $slug = preg_replace('/[^a-zA-Z0-9_-]+/', '_', $details['collecte']['nom']);
        PdfGenerator::outputPdfOrHtml($html, "rapport_cloture_{$slug}.pdf", !empty($_GET['html']));
    }

    public static function ficheEvenement(PDO $pdo, int $evenementId): never
    {
        $details = EvenementsController::getStatsAndDetails($pdo, $evenementId, '', false);
        if (!$details) {
            Helpers::error('Événement introuvable.', 404);
        }
        $settings = Database::getSettings($pdo);
        $html = PdfGenerator::buildFicheEvenementHtml(
            $details['evenement'],
            $details['soutiens_argent'],
            $details['soutiens_nature'],
            $details['stats']['total_argent_fcfa'],
            $settings
        );
        $slug = preg_replace('/[^a-zA-Z0-9_-]+/', '_', $details['evenement']['nom']);
        PdfGenerator::outputPdfOrHtml($html, "fiche_soutiens_{$slug}.pdf", !empty($_GET['html']));
    }

    public static function rapportEvenement(PDO $pdo, int $evenementId): never
    {
        $details = EvenementsController::getStatsAndDetails($pdo, $evenementId, '', false);
        if (!$details) {
            Helpers::error('Événement introuvable.', 404);
        }
        $argentRows = $details['soutiens_argent'];
        usort($argentRows, static fn(array $a, array $b): int => strcmp($a['date_soutien'], $b['date_soutien']) ?: ($a['id'] <=> $b['id']));

        $settings = Database::getSettings($pdo);
        $html = PdfGenerator::buildRapportEvenementHtml(
            $details['evenement'],
            $details['stats'],
            $argentRows,
            $details['soutiens_nature'],
            $settings
        );
        $slug = preg_replace('/[^a-zA-Z0-9_-]+/', '_', $details['evenement']['nom']);
        PdfGenerator::outputPdfOrHtml($html, "rapport_evenement_{$slug}.pdf", !empty($_GET['html']));
    }
}
