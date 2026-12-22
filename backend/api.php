<?php
declare(strict_types=1);

error_reporting(E_ALL);
ini_set('display_errors', '0');

require_once __DIR__ . '/src/Helpers.php';
require_once __DIR__ . '/src/NumberToWordsFr.php';
require_once __DIR__ . '/src/AuditLogger.php';
require_once __DIR__ . '/src/Auth.php';
require_once __DIR__ . '/src/Database.php';
require_once __DIR__ . '/src/PdfGenerator.php';

require_once __DIR__ . '/controllers/AuthController.php';
require_once __DIR__ . '/controllers/DashboardController.php';
require_once __DIR__ . '/controllers/MembresController.php';
require_once __DIR__ . '/controllers/CollectesController.php';
require_once __DIR__ . '/controllers/CotisationsController.php';
require_once __DIR__ . '/controllers/EvenementsController.php';
require_once __DIR__ . '/controllers/SoutiensController.php';
require_once __DIR__ . '/controllers/ReportsController.php';
require_once __DIR__ . '/controllers/JournalController.php';
require_once __DIR__ . '/controllers/BackupController.php';
require_once __DIR__ . '/controllers/SettingsController.php';

use AhlouSuna\Auth;
use AhlouSuna\Controllers\AuthController;
use AhlouSuna\Controllers\BackupController;
use AhlouSuna\Controllers\CollectesController;
use AhlouSuna\Controllers\CotisationsController;
use AhlouSuna\Controllers\DashboardController;
use AhlouSuna\Controllers\EvenementsController;
use AhlouSuna\Controllers\JournalController;
use AhlouSuna\Controllers\MembresController;
use AhlouSuna\Controllers\ReportsController;
use AhlouSuna\Controllers\SettingsController;
use AhlouSuna\Controllers\SoutiensController;
use AhlouSuna\Database;
use AhlouSuna\Helpers;

Helpers::sendCorsHeaders();

try {
    $pdo = Database::connection();
    $method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');

    // Détermination souple de la route (supporte ?route=..., PATH_INFO, mod_rewrite et php -S)
    $route = '';
    if (!empty($_GET['route']) && is_string($_GET['route'])) {
        $route = trim($_GET['route'], '/');
    } else {
        $uriPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
        $scriptName = $_SERVER['SCRIPT_NAME'] ?? '';
        $baseDir = rtrim(dirname($scriptName), '/\\');
        if ($baseDir !== '' && str_starts_with($uriPath, $baseDir)) {
            $uriPath = substr($uriPath, strlen($baseDir));
        }
        $uriPath = preg_replace('#^/api\.php#', '', $uriPath);
        $route = trim($uriPath, '/');
    }

    // Route publique : état du serveur
    if ($route === '' || $route === 'health') {
        Helpers::ok([
            'app' => 'Ahlou Suna API',
            'version' => '1.0.0',
            'db_driver' => Database::getDriver(),
            'dompdf_installed' => is_file(__DIR__ . '/vendor/autoload.php'),
            'time' => date('c'),
        ]);
    }

    // Route publique : connexion
    if ($method === 'POST' && $route === 'auth/login') {
        AuthController::login($pdo);
    }

    // Toutes les routes suivantes exigent un token de session valide
    $user = Auth::requireUser($pdo);

    // Authentification / compte
    if ($method === 'GET' && $route === 'auth/me') AuthController::me($pdo, $user);
    if ($method === 'POST' && $route === 'auth/logout') AuthController::logout($pdo, $user);
    if ($method === 'POST' && $route === 'auth/change-password') AuthController::changePassword($pdo, $user);

    // Tableau de bord
    if ($method === 'GET' && $route === 'dashboard') DashboardController::index($pdo);

    // Membres
    if ($method === 'GET' && $route === 'membres') MembresController::index($pdo);
    if ($method === 'POST' && $route === 'membres') MembresController::store($pdo, $user);
    if (preg_match('#^membres/(\d+)$#', $route, $m)) {
        $id = (int) $m[1];
        if ($method === 'GET') MembresController::show($pdo, $id);
        if ($method === 'PUT' || $method === 'PATCH') MembresController::update($pdo, $user, $id);
    }
    if (preg_match('#^membres/(\d+)/toggle-archive$#', $route, $m) && $method === 'POST') {
        MembresController::toggleArchive($pdo, $user, (int) $m[1]);
    }

    // Collectes
    if ($method === 'GET' && $route === 'collectes') CollectesController::index($pdo);
    if ($method === 'POST' && $route === 'collectes') CollectesController::store($pdo, $user);
    if (preg_match('#^collectes/(\d+)$#', $route, $m)) {
        $id = (int) $m[1];
        if ($method === 'GET') CollectesController::show($pdo, $id);
        if ($method === 'PUT' || $method === 'PATCH') CollectesController::update($pdo, $user, $id);
    }
    if (preg_match('#^collectes/(\d+)/cloturer$#', $route, $m) && $method === 'POST') {
        CollectesController::cloturer($pdo, $user, (int) $m[1]);
    }
    if (preg_match('#^collectes/(\d+)/reouvrir$#', $route, $m) && $method === 'POST') {
        CollectesController::reouvrir($pdo, $user, (int) $m[1]);
    }

    // Cotisations
    if ($method === 'POST' && $route === 'cotisations') CotisationsController::store($pdo, $user);
    if (preg_match('#^cotisations/(\d+)$#', $route, $m) && ($method === 'PUT' || $method === 'PATCH')) {
        CotisationsController::update($pdo, $user, (int) $m[1]);
    }
    if (preg_match('#^cotisations/(\d+)/annuler$#', $route, $m) && $method === 'POST') {
        CotisationsController::annuler($pdo, $user, (int) $m[1]);
    }

    // Événements
    if ($method === 'GET' && $route === 'evenements') EvenementsController::index($pdo);
    if ($method === 'POST' && $route === 'evenements') EvenementsController::store($pdo, $user);
    if (preg_match('#^evenements/(\d+)$#', $route, $m)) {
        $id = (int) $m[1];
        if ($method === 'GET') EvenementsController::show($pdo, $id);
        if ($method === 'PUT' || $method === 'PATCH') EvenementsController::update($pdo, $user, $id);
    }
    if (preg_match('#^evenements/(\d+)/cloturer$#', $route, $m) && $method === 'POST') {
        EvenementsController::cloturer($pdo, $user, (int) $m[1]);
    }
    if (preg_match('#^evenements/(\d+)/reouvrir$#', $route, $m) && $method === 'POST') {
        EvenementsController::reouvrir($pdo, $user, (int) $m[1]);
    }

    // Soutiens
    if ($method === 'POST' && $route === 'soutiens') SoutiensController::store($pdo, $user);
    if (preg_match('#^soutiens/(\d+)$#', $route, $m) && ($method === 'PUT' || $method === 'PATCH')) {
        SoutiensController::update($pdo, $user, (int) $m[1]);
    }
    if (preg_match('#^soutiens/(\d+)/annuler$#', $route, $m) && $method === 'POST') {
        SoutiensController::annuler($pdo, $user, (int) $m[1]);
    }

    // Rapports & Fiches PDF A4
    if ($method === 'GET' && preg_match('#^reports/collectes/(\d+)/fiche$#', $route, $m)) {
        ReportsController::ficheCollecte($pdo, (int) $m[1]);
    }
    if ($method === 'GET' && preg_match('#^reports/collectes/(\d+)/rapport$#', $route, $m)) {
        ReportsController::rapportCollecte($pdo, (int) $m[1]);
    }
    if ($method === 'GET' && preg_match('#^reports/evenements/(\d+)/fiche$#', $route, $m)) {
        ReportsController::ficheEvenement($pdo, (int) $m[1]);
    }
    if ($method === 'GET' && preg_match('#^reports/evenements/(\d+)/rapport$#', $route, $m)) {
        ReportsController::rapportEvenement($pdo, (int) $m[1]);
    }

    // Journal, Sauvegarde, Paramètres
    if ($method === 'GET' && $route === 'journal') JournalController::index($pdo);
    if ($method === 'GET' && $route === 'backup/download') BackupController::download($pdo, $user);
    if ($method === 'GET' && $route === 'settings') SettingsController::show($pdo);
    if (($method === 'PUT' || $method === 'POST') && $route === 'settings') SettingsController::update($pdo, $user);

    Helpers::error("Route introuvable : {$method} /{$route}", 404);
} catch (Throwable $e) {
    Helpers::error('Erreur serveur : ' . $e->getMessage(), 500);
}
