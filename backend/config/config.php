<?php
declare(strict_types=1);

return [
    'app_name' => 'Ahlou Suna',
    'timezone' => 'Africa/Dakar',
    // 'auto' : tente MySQL (XAMPP), puis bascule sur SQLite si MySQL n'est pas démarré.
    // 'mysql' : force MySQL (recommandé en production).
    // 'sqlite' : force SQLite.
    'db_driver' => getenv('AHLOU_DB_DRIVER') ?: 'auto',
    'mysql' => [
        'host' => getenv('AHLOU_DB_HOST') ?: '127.0.0.1',
        'port' => (int) (getenv('AHLOU_DB_PORT') ?: 3306),
        'database' => getenv('AHLOU_DB_NAME') ?: 'ahlou_suna',
        'username' => getenv('AHLOU_DB_USER') ?: 'root',
        'password' => getenv('AHLOU_DB_PASS') ?: '',
        'charset' => 'utf8mb4',
    ],
    'sqlite' => [
        'path' => __DIR__ . '/../database/ahlou_suna.sqlite',
    ],
    // Durée d'expiration d'une session token (en secondes : 7 jours par défaut)
    'session_ttl' => 60 * 60 * 24 * 7,
    // Compte administrateur initial (créé uniquement si la table utilisateurs est vide)
    'default_admin' => [
        'identifiant' => 'tresorier',
        'nom_complet' => 'Trésorier Ahlou Suna',
        'password' => 'AhlouSuna2026!',
    ],
    'seed_demo_data' => true,
];
