<?php
declare(strict_types=1);

namespace AhlouSuna;

final class PdfGenerator
{
    private static function logoTag(): string
    {
        $path = __DIR__ . '/../assets/logo.jpg';
        if (!is_file($path)) {
            return '';
        }
        $b64 = base64_encode((string) file_get_contents($path));
        return '<td style="width:58px;vertical-align:middle;padding-right:10px;">'
            . '<img src="data:image/jpeg;base64,' . $b64 . '" style="width:48px;height:48px;border-radius:24px;" alt="Logo Ahlou Suna">'
            . '</td>';
    }

    public static function outputPdfOrHtml(string $html, string $filename, bool $forceHtml = false): never
    {
        $autoload = __DIR__ . '/../vendor/autoload.php';
        if (!$forceHtml && is_file($autoload)) {
            require_once $autoload;
            if (class_exists('\\Dompdf\\Dompdf')) {
                $options = new \Dompdf\Options();
                $options->set('defaultFont', 'DejaVu Sans');
                $options->set('isRemoteEnabled', false);
                $options->set('isPhpEnabled', true);
                $options->set('isHtml5ParserEnabled', true);

                $dompdf = new \Dompdf\Dompdf($options);
                $dompdf->loadHtml($html, 'UTF-8');
                $dompdf->setPaper('A4', 'portrait');
                $dompdf->render();

                // Ajouter le numéro de page "Page X / Y" et pied de page officiel
                $canvas = $dompdf->getCanvas();
                $font = $dompdf->getFontMetrics()->getFont('DejaVu Sans', 'normal');
                $w = $canvas->get_width();
                $h = $canvas->get_height();
                $canvas->page_text(34, $h - 30, "Document généré par l'application Ahlou Suna", $font, 8.5, [0.42, 0.45, 0.43]);
                $canvas->page_text($w - 86, $h - 30, 'Page {PAGE_NUM} / {PAGE_COUNT}', $font, 8.5, [0.42, 0.45, 0.43]);

                $dompdf->stream($filename, ['Attachment' => false]);
                exit;
            }
        }

        // Fallback propre : version HTML A4 prête à imprimer (Ctrl+P -> Enregistrer en PDF)
        header('Content-Type: text/html; charset=utf-8');
        $printBanner = '<div class="no-print" style="background:#1B5E42;color:#fff;padding:10px 18px;font-family:sans-serif;display:flex;justify-content:space-between;align-items:center;margin-bottom:14px;">'
            . '<span>Aperçu A4 — DomPDF non installé : utilisez Imprimer / Enregistrer en PDF</span>'
            . '<button onclick="window.print()" style="background:#fff;color:#1B5E42;border:none;padding:6px 14px;border-radius:6px;font-weight:700;cursor:pointer;">Imprimer / PDF</button>'
            . '</div>';
        echo str_replace('<body>', '<body>' . $printBanner, $html);
        exit;
    }

    private static function baseStyles(): string
    {
        return <<<'CSS'
@page { margin: 28px 34px 48px 34px; }
* { box-sizing: border-box; }
body {
    font-family: "DejaVu Sans", Arial, sans-serif;
    font-size: 9.5pt;
    color: #1F2622;
    margin: 0;
    padding: 0;
}
.header {
    width: 100%;
    border-bottom: 2px solid #1B5E42;
    padding-bottom: 10px;
    margin-bottom: 14px;
}
.header table { width: 100%; border-collapse: collapse; }
.org-name {
    font-size: 9.5pt;
    font-weight: bold;
    color: #1B5E42;
    letter-spacing: 1.2px;
    text-transform: uppercase;
    margin: 0 0 3px 0;
}
.doc-title {
    font-size: 20pt;
    font-weight: bold;
    color: #1F2622;
    margin: 0;
}
.doc-sub {
    font-size: 9.5pt;
    color: #363E39;
    margin: 3px 0 0 0;
}
.edit-date {
    text-align: right;
    vertical-align: bottom;
    font-size: 8.5pt;
    color: #5D645F;
}
.meta-grid {
    width: 100%;
    border-collapse: collapse;
    margin-bottom: 14px;
}
.meta-grid td {
    vertical-align: top;
    padding-right: 12px;
}
.meta-label {
    font-size: 7.5pt;
    color: #6B726D;
    margin-bottom: 2px;
}
.meta-val {
    font-size: 10pt;
    font-weight: bold;
    color: #1F2622;
}
table.data-table {
    width: 100%;
    border-collapse: collapse;
    margin-top: 6px;
    margin-bottom: 14px;
}
table.data-table thead th {
    background: #EBF2EE;
    color: #1F2622;
    font-size: 8.5pt;
    font-weight: bold;
    text-align: left;
    padding: 7px 8px;
    border-top: 1px solid #9CB8A8;
    border-bottom: 1px solid #9CB8A8;
}
table.data-table tbody td {
    padding: 6.5px 8px;
    border-bottom: 1px solid #E5E2D7;
    font-size: 8.8pt;
    vertical-align: top;
}
.right { text-align: right !important; }
.bold { font-weight: bold; }
tr.total-row td {
    background: #EBF2EE;
    font-weight: bold;
    border-top: 1.5px solid #1B5E42;
    border-bottom: 1.5px solid #1B5E42;
    padding: 8px;
    font-size: 9.5pt;
}
tr.subtotal-row td {
    background: #F7F6F1;
    font-weight: bold;
    padding: 7px 8px;
}
.amount-words {
    font-size: 9.2pt;
    margin: 12px 0 26px 0;
    line-height: 1.45;
}
.kpi-table {
    width: 100%;
    border-collapse: separate;
    border-spacing: 8px 0;
    margin: 0 -8px 16px -8px;
}
.kpi-card {
    border: 1px solid #E1DDD0;
    border-radius: 6px;
    padding: 10px 12px;
    background: #FFFFFF;
    vertical-align: top;
    width: 25%;
}
.kpi-card.primary {
    background: #ECF3EF;
    border-color: #CFE0D6;
}
.kpi-label {
    font-size: 7.5pt;
    color: #5F6762;
    margin-bottom: 4px;
}
.kpi-value {
    font-size: 14pt;
    font-weight: bold;
    color: #1F2622;
    margin-bottom: 2px;
}
.kpi-sub {
    font-size: 7.5pt;
    color: #5F6762;
}
.section-title {
    font-size: 11.5pt;
    font-weight: bold;
    color: #1F2622;
    margin: 14px 0 8px 0;
}
.bar-wrap {
    width: 100%;
    border-collapse: collapse;
    height: 12px;
    margin-bottom: 10px;
}
.bar-wrap td {
    height: 12px;
    padding: 0;
}
.dot {
    display: inline-block;
    width: 8px;
    height: 8px;
    border-radius: 2px;
    margin-right: 5px;
    vertical-align: middle;
}
.non-cotisants-grid {
    width: 100%;
    border-collapse: collapse;
    margin: 6px 0 12px 0;
}
.non-cotisants-grid td {
    width: 33.33%;
    padding: 3px 6px 3px 0;
    font-size: 8.8pt;
    font-weight: bold;
    color: #1F2622;
}
.signatures {
    width: 100%;
    border-collapse: collapse;
    margin-top: 34px;
    page-break-inside: avoid;
}
.signatures td {
    width: 48%;
    vertical-align: top;
    padding-top: 6px;
}
.sig-line {
    border-top: 1px solid #59605B;
    margin-right: 28px;
    padding-top: 5px;
    font-size: 9pt;
    font-weight: bold;
    color: #1F2622;
}
.sig-name {
    font-size: 8.2pt;
    font-weight: normal;
    color: #5F6762;
    margin-top: 2px;
}
.note-muted {
    font-size: 8.5pt;
    color: #5D645F;
    margin: 10px 0 16px 0;
    line-height: 1.45;
}
.badge-nature {
    background: #F4EEDC;
    color: #6B571A;
    padding: 2px 6px;
    border-radius: 4px;
    font-size: 7.5pt;
    font-weight: bold;
}
@media print {
    .no-print { display: none !important; }
}
CSS;
    }

    public static function buildFicheCollecteHtml(array $collecte, array $rows, int $total, array $settings): string
    {
        $esc = [Helpers::class, 'escapeHtml'];
        $orgNom = strtoupper($settings['association_nom'] ?? 'Ahlou Suna');
        $statutLabel = $collecte['statut'] === 'cloturee' ? 'Clôturée' : 'Ouverte';
        $nb = count($rows);
        $periode = 'Du ' . Helpers::formatDateFr($collecte['date_debut'], false) . ' au ' . Helpers::formatDateFr($collecte['date_fin'], true);
        $editDate = date('d/m/Y');
        $montantLettres = NumberToWordsFr::toFcfaWords($total);

        $tbody = '';
        $i = 1;
        foreach ($rows as $r) {
            $tbody .= '<tr>'
                . '<td>' . $i++ . '</td>'
                . '<td class="bold">' . $esc($r['membre_nom']) . '</td>'
                . '<td>' . $esc($r['membre_telephone'] ?: '—') . '</td>'
                . '<td class="right bold">' . Helpers::formatFcfa($r['montant_fcfa']) . '</td>'
                . '<td>' . $esc(Helpers::modePaiementLabel($r['mode_paiement'])) . '</td>'
                . '<td>' . $esc(Helpers::formatDateFr($r['date_versement'], false)) . '</td>'
                . '</tr>';
        }
        if ($nb === 0) {
            $tbody = '<tr><td colspan="6" style="text-align:center;color:#6B726D;padding:16px;">Aucune cotisation active enregistrée.</td></tr>';
        }

        $tresorierNom = trim((string) ($settings['nom_tresorier'] ?? ''));
        $presidentNom = trim((string) ($settings['nom_president'] ?? ''));
        $logoTd = self::logoTag();

        $css = self::baseStyles();
        return <<<HTML
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="UTF-8"><title>Fiche des cotisations - {$esc($collecte['nom'])}</title><style>{$css}</style></head>
<body>
    <div class="header">
        <table>
            <tr>
                {$logoTd}
                <td>
                    <div class="org-name">{$esc($orgNom)}</div>
                    <h1 class="doc-title">Fiche des cotisations</h1>
                </td>
                <td class="edit-date">Éditée le {$editDate}</td>
            </tr>
        </table>
    </div>

    <table class="meta-grid">
        <tr>
            <td style="width:36%;">
                <div class="meta-label">Collecte</div>
                <div class="meta-val">{$esc($collecte['nom'])}</div>
            </td>
            <td style="width:34%;">
                <div class="meta-label">Période</div>
                <div class="meta-val">{$esc($periode)}</div>
            </td>
            <td style="width:30%;">
                <div class="meta-label">Statut</div>
                <div class="meta-val">{$statutLabel} · {$nb} cotisation(s)</div>
            </td>
        </tr>
    </table>

    <table class="data-table">
        <thead>
            <tr>
                <th style="width:6%;">N°</th>
                <th style="width:30%;">Nom</th>
                <th style="width:19%;">Téléphone</th>
                <th class="right" style="width:17%;">Montant (FCFA)</th>
                <th style="width:17%;">Mode</th>
                <th style="width:11%;">Date</th>
            </tr>
        </thead>
        <tbody>
            {$tbody}
            <tr class="total-row">
                <td colspan="3">Total général</td>
                <td class="right">{$esc(Helpers::formatFcfa($total))}</td>
                <td colspan="2">FCFA</td>
            </tr>
        </tbody>
    </table>

    <p class="amount-words">
        Arrêté la présente fiche à la somme de <strong>{$esc($montantLettres)}</strong>.
    </p>

    <table class="signatures">
        <tr>
            <td>
                <div class="sig-line">Le Trésorier</div>
                <div class="sig-name">{$esc($tresorierNom)}</div>
            </td>
            <td>
                <div class="sig-line">L’Amiir</div>
                <div class="sig-name">{$esc($presidentNom)}</div>
            </td>
        </tr>
    </table>
</body>
</html>
HTML;
    }

    public static function buildRapportCollecteHtml(array $collecte, array $stats, array $nonCotisants, array $cotisations, array $settings): string
    {
        $esc = [Helpers::class, 'escapeHtml'];
        $orgNom = strtoupper($settings['association_nom'] ?? 'Ahlou Suna');
        $periode = 'du ' . Helpers::formatDateFr($collecte['date_debut'], false) . ' au ' . Helpers::formatDateFr($collecte['date_fin'], true);
        $dateCloture = $collecte['cloturee_at']
            ? 'Clôturée le ' . Helpers::formatDateFr($collecte['cloturee_at'])
            : 'Édité le ' . date('d/m/Y') . ' (en cours)';

        $total = (int) $stats['total_fcfa'];
        $nb = (int) $stats['nb_cotisations'];
        $nbMembresCotis = (int) $stats['nb_membres_cotisants'];
        $nbMembresActifs = (int) $stats['nb_membres_actifs'];
        $moyenne = (int) $stats['moyenne_fcfa'];
        $minVal = (int) $stats['min_fcfa'];
        $maxVal = (int) $stats['max_fcfa'];

        $modes = $stats['par_mode'];
        $pctEsp = $total > 0 ? round(($modes['especes']['montant'] / $total) * 100, 1) : 0;
        $pctWave = $total > 0 ? round(($modes['wave']['montant'] / $total) * 100, 1) : 0;
        $pctOm = $total > 0 ? round(($modes['orange_money']['montant'] / $total) * 100, 1) : 0;

        // Barre horizontale proportionnelle
        $barCells = '';
        if ($total > 0) {
            if ($pctEsp > 0) $barCells .= '<td style="width:' . $pctEsp . '%;background:#184D37;"></td>';
            if ($pctWave > 0) $barCells .= '<td style="width:' . $pctWave . '%;background:#74AA8F;"></td>';
            if ($pctOm > 0) $barCells .= '<td style="width:' . $pctOm . '%;background:#E4C45D;"></td>';
        } else {
            $barCells = '<td style="width:100%;background:#E8E5DA;"></td>';
        }

        // Grille des non-cotisants (3 colonnes)
        $nonCotHtml = '';
        $nbNon = count($nonCotisants);
        if ($nbNon === 0) {
            $nonCotHtml = '<p class="note-muted">Tous les membres actifs ont cotisé pour cette collecte.</p>';
        } else {
            $nonCotHtml = '<p class="note-muted" style="margin-bottom:6px;">' . $nbNon . ' membre(s) actif(s) n’ont pas versé de cotisation pendant cette collecte.</p>';
            $nonCotHtml .= '<table class="non-cotisants-grid">';
            foreach (array_chunk($nonCotisants, 3) as $chunk) {
                $nonCotHtml .= '<tr>';
                for ($k = 0; $k < 3; $k++) {
                    $label = isset($chunk[$k]) ? $esc($chunk[$k]['nom_complet']) : '';
                    $nonCotHtml .= '<td>' . $label . '</td>';
                }
                $nonCotHtml .= '</tr>';
            }
            $nonCotHtml .= '</table>';
        }

        // Liste complète des versements triée par date
        $detailRows = '';
        $idx = 1;
        foreach ($cotisations as $c) {
            $detailRows .= '<tr>'
                . '<td>' . $idx++ . '</td>'
                . '<td>' . $esc(Helpers::formatDateFr($c['date_versement'])) . '</td>'
                . '<td class="bold">' . $esc($c['membre_nom']) . '</td>'
                . '<td>' . $esc(Helpers::modePaiementLabel($c['mode_paiement'])) . '</td>'
                . '<td>' . $esc($c['reference_transaction'] ?: '—') . '</td>'
                . '<td class="right bold">' . Helpers::formatFcfa($c['montant_fcfa']) . '</td>'
                . '</tr>';
        }
        if (empty($cotisations)) {
            $detailRows = '<tr><td colspan="6" style="text-align:center;color:#6B726D;padding:12px;">Aucun versement enregistré.</td></tr>';
        }

        $tresorierNom = trim((string) ($settings['nom_tresorier'] ?? ''));
        $presidentNom = trim((string) ($settings['nom_president'] ?? ''));
        $logoTd = self::logoTag();
        $css = self::baseStyles();
        $fmtPct = static fn(float $p): string => str_replace('.', ',', number_format($p, 1)) . ' %';

        return <<<HTML
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="UTF-8"><title>Rapport de clôture - {$esc($collecte['nom'])}</title><style>{$css}</style></head>
<body>
    <div class="header">
        <table>
            <tr>
                {$logoTd}
                <td>
                    <div class="org-name">{$esc($orgNom)}</div>
                    <h1 class="doc-title">Rapport de clôture</h1>
                    <p class="doc-sub"><strong>{$esc($collecte['nom'])}</strong> · {$esc($periode)}</p>
                </td>
                <td class="edit-date">{$esc($dateCloture)}</td>
            </tr>
        </table>
    </div>

    <table class="kpi-table">
        <tr>
            <td class="kpi-card primary">
                <div class="kpi-label">Total collecté</div>
                <div class="kpi-value">{$esc(Helpers::formatFcfa($total))}</div>
                <div class="kpi-sub">FCFA</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Cotisations</div>
                <div class="kpi-value">{$nb}</div>
                <div class="kpi-sub">versements</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Membres ayant cotisé</div>
                <div class="kpi-value">{$nbMembresCotis}</div>
                <div class="kpi-sub">sur {$nbMembresActifs} membres actifs</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Montant moyen</div>
                <div class="kpi-value">{$esc(Helpers::formatFcfa($moyenne))}</div>
                <div class="kpi-sub">de {$esc(Helpers::formatFcfa($minVal))} à {$esc(Helpers::formatFcfa($maxVal))} FCFA</div>
            </td>
        </tr>
    </table>

    <div class="section-title">Répartition par mode de paiement</div>
    <table class="bar-wrap"><tr>{$barCells}</tr></table>

    <table class="data-table">
        <thead>
            <tr>
                <th style="width:42%;">Mode de paiement</th>
                <th class="right" style="width:18%;">Versements</th>
                <th class="right" style="width:24%;">Montant (FCFA)</th>
                <th class="right" style="width:16%;">Part</th>
            </tr>
        </thead>
        <tbody>
            <tr>
                <td class="bold"><span class="dot" style="background:#184D37;"></span>Espèces</td>
                <td class="right">{$modes['especes']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['especes']['montant']))}</td>
                <td class="right">{$fmtPct($pctEsp)}</td>
            </tr>
            <tr>
                <td class="bold"><span class="dot" style="background:#74AA8F;"></span>Wave</td>
                <td class="right">{$modes['wave']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['wave']['montant']))}</td>
                <td class="right">{$fmtPct($pctWave)}</td>
            </tr>
            <tr>
                <td class="bold"><span class="dot" style="background:#E4C45D;"></span>Orange Money</td>
                <td class="right">{$modes['orange_money']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['orange_money']['montant']))}</td>
                <td class="right">{$fmtPct($pctOm)}</td>
            </tr>
            <tr class="total-row">
                <td>Total</td>
                <td class="right">{$nb}</td>
                <td class="right">{$esc(Helpers::formatFcfa($total))}</td>
                <td class="right">100 %</td>
            </tr>
        </tbody>
    </table>

    <div class="section-title">Membres n’ayant pas cotisé</div>
    {$nonCotHtml}

    <p class="note-muted">
        Montant arrêté en lettres : <strong>{$esc(NumberToWordsFr::toFcfaWords($total))}</strong>.
        Les versements annulés sont exclus des totaux et conservés dans le journal d’audit.
    </p>

    <div class="section-title">Liste complète des versements (triée par date)</div>
    <table class="data-table">
        <thead>
            <tr>
                <th style="width:6%;">N°</th>
                <th style="width:14%;">Date</th>
                <th style="width:30%;">Membre</th>
                <th style="width:17%;">Mode</th>
                <th style="width:17%;">Référence</th>
                <th class="right" style="width:16%;">Montant (FCFA)</th>
            </tr>
        </thead>
        <tbody>
            {$detailRows}
        </tbody>
    </table>

    <table class="signatures">
        <tr>
            <td>
                <div class="sig-line">Le Trésorier</div>
                <div class="sig-name">{$esc($tresorierNom)}</div>
            </td>
            <td>
                <div class="sig-line">L’Amiir</div>
                <div class="sig-name">{$esc($presidentNom)}</div>
            </td>
        </tr>
    </table>
</body>
</html>
HTML;
    }

    public static function buildFicheEvenementHtml(array $evt, array $argentRows, array $natureRows, int $totalArgent, array $settings): string
    {
        $esc = [Helpers::class, 'escapeHtml'];
        $orgNom = strtoupper($settings['association_nom'] ?? 'Ahlou Suna');
        $statutLabel = $evt['statut'] === 'cloture' ? 'Clôturé' : 'Ouvert';
        $editDate = date('d/m/Y');
        $montantLettres = NumberToWordsFr::toFcfaWords($totalArgent);

        $tbody = '';
        $i = 1;
        foreach ($argentRows as $r) {
            $nom = $r['anonyme'] ? 'Anonyme' : ($r['nom_donateur'] ?: 'Donateur');
            $membreTag = $r['est_membre'] ? 'Membre' : 'Non-membre';
            $tbody .= '<tr>'
                . '<td>' . $i++ . '</td>'
                . '<td class="bold">' . $esc($nom) . '</td>'
                . '<td>' . $esc($r['telephone'] ?: '—') . '</td>'
                . '<td>' . $membreTag . '</td>'
                . '<td class="right bold">' . Helpers::formatFcfa($r['montant_fcfa']) . '</td>'
                . '<td>' . $esc(Helpers::modePaiementLabel($r['mode_paiement'])) . '</td>'
                . '<td>' . $esc(Helpers::formatDateFr($r['date_soutien'], false)) . '</td>'
                . '</tr>';
        }
        if (empty($argentRows)) {
            $tbody = '<tr><td colspan="7" style="text-align:center;color:#6B726D;padding:14px;">Aucun soutien en argent enregistré.</td></tr>';
        }

        $natureSection = '';
        if (!empty($natureRows)) {
            $nBody = '';
            $j = 1;
            foreach ($natureRows as $r) {
                $nom = $r['anonyme'] ? 'Anonyme' : ($r['nom_donateur'] ?: 'Donateur');
                $valEst = $r['valeur_estimee_fcfa'] ? Helpers::formatFcfa($r['valeur_estimee_fcfa']) . ' FCFA' : 'Non estimée';
                $nBody .= '<tr>'
                    . '<td>' . $j++ . '</td>'
                    . '<td class="bold">' . $esc($nom) . '</td>'
                    . '<td>' . $esc($r['nature_don'] ?: '—') . '</td>'
                    . '<td>' . $esc($r['quantite'] ?: '—') . '</td>'
                    . '<td class="right">' . $esc($valEst) . '</td>'
                    . '</tr>';
            }
            $natureSection = <<<HTML
<div class="section-title">Dons en nature (hors total en argent)</div>
<table class="data-table">
    <thead>
        <tr>
            <th style="width:6%;">N°</th>
            <th style="width:28%;">Donateur</th>
            <th style="width:32%;">Nature du don</th>
            <th style="width:16%;">Quantité</th>
            <th class="right" style="width:18%;">Valeur estimée</th>
        </tr>
    </thead>
    <tbody>{$nBody}</tbody>
</table>
HTML;
        }

        $tresorierNom = trim((string) ($settings['nom_tresorier'] ?? ''));
        $presidentNom = trim((string) ($settings['nom_president'] ?? ''));
        $logoTd = self::logoTag();
        $css = self::baseStyles();

        return <<<HTML
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="UTF-8"><title>Fiche des soutiens - {$esc($evt['nom'])}</title><style>{$css}</style></head>
<body>
    <div class="header">
        <table>
            <tr>
                {$logoTd}
                <td>
                    <div class="org-name">{$esc($orgNom)}</div>
                    <h1 class="doc-title">Fiche des soutiens</h1>
                </td>
                <td class="edit-date">Éditée le {$editDate}</td>
            </tr>
        </table>
    </div>

    <table class="meta-grid">
        <tr>
            <td style="width:32%;">
                <div class="meta-label">Événement</div>
                <div class="meta-val">{$esc($evt['nom'])}</div>
            </td>
            <td style="width:22%;">
                <div class="meta-label">Date</div>
                <div class="meta-val">{$esc(Helpers::formatDateFr($evt['date_evenement']))}</div>
            </td>
            <td style="width:28%;">
                <div class="meta-label">Lieu</div>
                <div class="meta-val">{$esc($evt['lieu'] ?: 'Non précisé')}</div>
            </td>
            <td style="width:18%;">
                <div class="meta-label">Statut</div>
                <div class="meta-val">{$statutLabel}</div>
            </td>
        </tr>
    </table>

    <table class="data-table">
        <thead>
            <tr>
                <th style="width:5%;">N°</th>
                <th style="width:24%;">Donateur</th>
                <th style="width:15%;">Téléphone</th>
                <th style="width:13%;">Statut</th>
                <th class="right" style="width:16%;">Montant (FCFA)</th>
                <th style="width:17%;">Mode</th>
                <th style="width:10%;">Date</th>
            </tr>
        </thead>
        <tbody>
            {$tbody}
            <tr class="total-row">
                <td colspan="4">Total général (en argent)</td>
                <td class="right">{$esc(Helpers::formatFcfa($totalArgent))}</td>
                <td colspan="2">FCFA</td>
            </tr>
        </tbody>
    </table>

    <p class="amount-words">
        Arrêté la présente fiche (soutiens en argent) à la somme de <strong>{$esc($montantLettres)}</strong>.
    </p>

    {$natureSection}

    <table class="signatures">
        <tr>
            <td>
                <div class="sig-line">Le Trésorier</div>
                <div class="sig-name">{$esc($tresorierNom)}</div>
            </td>
            <td>
                <div class="sig-line">L’Amiir</div>
                <div class="sig-name">{$esc($presidentNom)}</div>
            </td>
        </tr>
    </table>
</body>
</html>
HTML;
    }

    public static function buildRapportEvenementHtml(array $evt, array $stats, array $argentRows, array $natureRows, array $settings): string
    {
        $esc = [Helpers::class, 'escapeHtml'];
        $orgNom = strtoupper($settings['association_nom'] ?? 'Ahlou Suna');
        $dateCloture = $evt['cloture_at']
            ? 'Clôturé le ' . Helpers::formatDateFr($evt['cloture_at'])
            : 'Édité le ' . date('d/m/Y') . ' (en cours)';

        $total = (int) $stats['total_argent_fcfa'];
        $nbArgent = (int) $stats['nb_soutiens_argent'];
        $nbNature = (int) $stats['nb_soutiens_nature'];
        $moyenne = (int) $stats['moyenne_fcfa'];
        $minVal = (int) $stats['min_fcfa'];
        $maxVal = (int) $stats['max_fcfa'];

        $modes = $stats['par_mode'];
        $pctEsp = $total > 0 ? round(($modes['especes']['montant'] / $total) * 100, 1) : 0;
        $pctWave = $total > 0 ? round(($modes['wave']['montant'] / $total) * 100, 1) : 0;
        $pctOm = $total > 0 ? round(($modes['orange_money']['montant'] / $total) * 100, 1) : 0;

        $barCells = '';
        if ($total > 0) {
            if ($pctEsp > 0) $barCells .= '<td style="width:' . $pctEsp . '%;background:#184D37;"></td>';
            if ($pctWave > 0) $barCells .= '<td style="width:' . $pctWave . '%;background:#74AA8F;"></td>';
            if ($pctOm > 0) $barCells .= '<td style="width:' . $pctOm . '%;background:#E4C45D;"></td>';
        } else {
            $barCells = '<td style="width:100%;background:#E8E5DA;"></td>';
        }

        $fmtPct = static fn(float $p): string => str_replace('.', ',', number_format($p, 1)) . ' %';

        $argentTable = '';
        $i = 1;
        foreach ($argentRows as $r) {
            $nom = $r['anonyme'] ? 'Anonyme' : ($r['nom_donateur'] ?: 'Donateur');
            $argentTable .= '<tr>'
                . '<td>' . $i++ . '</td>'
                . '<td>' . $esc(Helpers::formatDateFr($r['date_soutien'])) . '</td>'
                . '<td class="bold">' . $esc($nom) . '</td>'
                . '<td>' . ($r['est_membre'] ? 'Membre' : 'Non-membre') . '</td>'
                . '<td>' . $esc(Helpers::modePaiementLabel($r['mode_paiement'])) . '</td>'
                . '<td class="right bold">' . Helpers::formatFcfa($r['montant_fcfa']) . '</td>'
                . '</tr>';
        }
        if (empty($argentRows)) {
            $argentTable = '<tr><td colspan="6" style="text-align:center;color:#6B726D;padding:12px;">Aucun soutien en argent.</td></tr>';
        }

        $natureHtml = '';
        if (!empty($natureRows)) {
            $nBody = '';
            $j = 1;
            foreach ($natureRows as $r) {
                $nom = $r['anonyme'] ? 'Anonyme' : ($r['nom_donateur'] ?: 'Donateur');
                $val = $r['valeur_estimee_fcfa'] ? Helpers::formatFcfa($r['valeur_estimee_fcfa']) . ' FCFA' : 'Non estimée';
                $nBody .= '<tr>'
                    . '<td>' . $j++ . '</td>'
                    . '<td class="bold">' . $esc($nom) . '</td>'
                    . '<td>' . $esc($r['nature_don'] ?: '—') . '</td>'
                    . '<td>' . $esc($r['quantite'] ?: '—') . '</td>'
                    . '<td class="right">' . $esc($val) . '</td>'
                    . '</tr>';
            }
            $natureHtml = <<<HTML
<div class="section-title">Soutiens en nature (listés à part — exclus du total en argent)</div>
<table class="data-table">
    <thead>
        <tr>
            <th style="width:6%;">N°</th>
            <th style="width:28%;">Donateur</th>
            <th style="width:32%;">Nature</th>
            <th style="width:16%;">Quantité</th>
            <th class="right" style="width:18%;">Valeur estimée</th>
        </tr>
    </thead>
    <tbody>{$nBody}</tbody>
</table>
HTML;
        }

        $tresorierNom = trim((string) ($settings['nom_tresorier'] ?? ''));
        $presidentNom = trim((string) ($settings['nom_president'] ?? ''));
        $logoTd = self::logoTag();
        $css = self::baseStyles();

        return <<<HTML
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="UTF-8"><title>Rapport de clôture - {$esc($evt['nom'])}</title><style>{$css}</style></head>
<body>
    <div class="header">
        <table>
            <tr>
                {$logoTd}
                <td>
                    <div class="org-name">{$esc($orgNom)}</div>
                    <h1 class="doc-title">Rapport de clôture</h1>
                    <p class="doc-sub"><strong>{$esc($evt['nom'])}</strong> · {$esc(Helpers::formatDateFr($evt['date_evenement']))} · {$esc($evt['lieu'])}</p>
                </td>
                <td class="edit-date">{$esc($dateCloture)}</td>
            </tr>
        </table>
    </div>

    <table class="kpi-table">
        <tr>
            <td class="kpi-card primary">
                <div class="kpi-label">Total collecté (argent)</div>
                <div class="kpi-value">{$esc(Helpers::formatFcfa($total))}</div>
                <div class="kpi-sub">FCFA</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Soutiens en argent</div>
                <div class="kpi-value">{$nbArgent}</div>
                <div class="kpi-sub">donateurs / versements</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Dons en nature</div>
                <div class="kpi-value">{$nbNature}</div>
                <div class="kpi-sub">listés séparément</div>
            </td>
            <td class="kpi-card">
                <div class="kpi-label">Montant moyen</div>
                <div class="kpi-value">{$esc(Helpers::formatFcfa($moyenne))}</div>
                <div class="kpi-sub">de {$esc(Helpers::formatFcfa($minVal))} à {$esc(Helpers::formatFcfa($maxVal))} FCFA</div>
            </td>
        </tr>
    </table>

    <div class="section-title">Répartition par mode de paiement</div>
    <table class="bar-wrap"><tr>{$barCells}</tr></table>

    <table class="data-table">
        <thead>
            <tr>
                <th style="width:42%;">Mode de paiement</th>
                <th class="right" style="width:18%;">Soutiens</th>
                <th class="right" style="width:24%;">Montant (FCFA)</th>
                <th class="right" style="width:16%;">Part</th>
            </tr>
        </thead>
        <tbody>
            <tr>
                <td class="bold"><span class="dot" style="background:#184D37;"></span>Espèces</td>
                <td class="right">{$modes['especes']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['especes']['montant']))}</td>
                <td class="right">{$fmtPct($pctEsp)}</td>
            </tr>
            <tr>
                <td class="bold"><span class="dot" style="background:#74AA8F;"></span>Wave</td>
                <td class="right">{$modes['wave']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['wave']['montant']))}</td>
                <td class="right">{$fmtPct($pctWave)}</td>
            </tr>
            <tr>
                <td class="bold"><span class="dot" style="background:#E4C45D;"></span>Orange Money</td>
                <td class="right">{$modes['orange_money']['count']}</td>
                <td class="right bold">{$esc(Helpers::formatFcfa($modes['orange_money']['montant']))}</td>
                <td class="right">{$fmtPct($pctOm)}</td>
            </tr>
            <tr class="total-row">
                <td>Total</td>
                <td class="right">{$nbArgent}</td>
                <td class="right">{$esc(Helpers::formatFcfa($total))}</td>
                <td class="right">100 %</td>
            </tr>
        </tbody>
    </table>

    <p class="note-muted">
        Montant arrêté en lettres (argent uniquement) : <strong>{$esc(NumberToWordsFr::toFcfaWords($total))}</strong>.
        Les soutiens annulés sont exclus des totaux.
    </p>

    <div class="section-title">Liste complète des soutiens en argent</div>
    <table class="data-table">
        <thead>
            <tr>
                <th style="width:6%;">N°</th>
                <th style="width:14%;">Date</th>
                <th style="width:30%;">Donateur</th>
                <th style="width:15%;">Statut</th>
                <th style="width:19%;">Mode</th>
                <th class="right" style="width:16%;">Montant (FCFA)</th>
            </tr>
        </thead>
        <tbody>{$argentTable}</tbody>
    </table>

    {$natureHtml}

    <table class="signatures">
        <tr>
            <td>
                <div class="sig-line">Le Trésorier</div>
                <div class="sig-name">{$esc($tresorierNom)}</div>
            </td>
            <td>
                <div class="sig-line">L’Amiir</div>
                <div class="sig-name">{$esc($presidentNom)}</div>
            </td>
        </tr>
    </table>
</body>
</html>
HTML;
    }
}
