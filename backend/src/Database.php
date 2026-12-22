<?php
declare(strict_types=1);

namespace AhlouSuna;

use PDO;
use PDOException;

final class Database
{
    private static ?PDO $pdo = null;
    private static string $activeDriver = '';
    private static array $config = [];

    public static function getConfig(): array
    {
        if (empty(self::$config)) {
            self::$config = require __DIR__ . '/../config/config.php';
        }
        return self::$config;
    }

    public static function getDriver(): string
    {
        if (self::$pdo === null) {
            self::connection();
        }
        return self::$activeDriver;
    }

    public static function connection(): PDO
    {
        if (self::$pdo !== null) {
            return self::$pdo;
        }

        $cfg = self::getConfig();
        date_default_timezone_set($cfg['timezone'] ?? 'Africa/Dakar');
        $mode = $cfg['db_driver'] ?? 'auto';

        if ($mode === 'mysql' || $mode === 'auto') {
            try {
                self::$pdo = self::connectMySql($cfg['mysql']);
                self::$activeDriver = 'mysql';
                self::ensureInitialized(self::$pdo, 'mysql', $cfg);
                return self::$pdo;
            } catch (PDOException $e) {
                if ($mode === 'mysql') {
                    throw $e;
                }
                // Fallback automatique vers SQLite si MySQL n'est pas démarré
            }
        }

        self::$pdo = self::connectSqlite($cfg['sqlite']);
        self::$activeDriver = 'sqlite';
        self::ensureInitialized(self::$pdo, 'sqlite', $cfg);
        return self::$pdo;
    }

    private static function connectMySql(array $m): PDO
    {
        $dsnNoDb = sprintf('mysql:host=%s;port=%d;charset=%s', $m['host'], $m['port'], $m['charset']);
        $pdo = new PDO($dsnNoDb, $m['username'], $m['password'], [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_TIMEOUT => 2,
        ]);
        $dbName = preg_replace('/[^a-zA-Z0-9_]/', '', $m['database']);
        $pdo->exec("CREATE DATABASE IF NOT EXISTS `{$dbName}` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
        $pdo->exec("USE `{$dbName}`");
        return $pdo;
    }

    private static function connectSqlite(array $s): PDO
    {
        $path = $s['path'];
        $dir = dirname($path);
        if (!is_dir($dir)) {
            mkdir($dir, 0775, true);
        }
        $pdo = new PDO('sqlite:' . $path, null, null, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
        $pdo->exec('PRAGMA foreign_keys = ON;');
        $pdo->exec('PRAGMA journal_mode = WAL;');
        return $pdo;
    }

    private static function ensureInitialized(PDO $pdo, string $driver, array $cfg): void
    {
        $hasUsers = false;
        try {
            $pdo->query('SELECT 1 FROM utilisateurs LIMIT 1');
            $hasUsers = true;
        } catch (PDOException) {
            $hasUsers = false;
        }

        if (!$hasUsers) {
            $schemaFile = $driver === 'mysql'
                ? __DIR__ . '/../database/schema_mysql.sql'
                : __DIR__ . '/../database/schema_sqlite.sql';
            $sql = file_get_contents($schemaFile);
            if ($sql !== false) {
                if ($driver === 'mysql') {
                    // Retirer CREATE DATABASE / USE déjà exécutés
                    $sql = preg_replace('/^\s*(CREATE DATABASE|USE)\b.*?;\s*$/mi', '', $sql);
                }
                foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
                    if ($statement !== '') {
                        $pdo->exec($statement);
                    }
                }
            }
        }

        // Créer le compte administrateur trésorier si absent
        $userCount = (int) $pdo->query('SELECT COUNT(*) FROM utilisateurs')->fetchColumn();
        if ($userCount === 0) {
            $admin = $cfg['default_admin'];
            $stmt = $pdo->prepare(
                'INSERT INTO utilisateurs (identifiant, nom_complet, mot_de_passe, role, created_at, updated_at)
                 VALUES (:ident, :nom, :pwd, :role, :now, :now)'
            );
            $now = date('Y-m-d H:i:s');
            $stmt->execute([
                ':ident' => $admin['identifiant'],
                ':nom' => $admin['nom_complet'],
                ':pwd' => password_hash($admin['password'], PASSWORD_BCRYPT),
                ':role' => 'tresorier',
                ':now' => $now,
            ]);

            self::seedDefaultSettings($pdo);
            if (!empty($cfg['seed_demo_data'])) {
                self::seedDemoData($pdo, (int) $pdo->lastInsertId());
            }
        }
    }

    private static function seedDefaultSettings(PDO $pdo): void
    {
        $defaults = [
            'association_nom' => 'Ahlou Suna',
            'association_sous_titre' => 'Association religieuse et sociale',
            'association_adresse' => 'Dakar, Sénégal',
            'association_telephone' => '+221 77 000 00 00',
            'nom_tresorier' => '',
            'nom_president' => '',
        ];
        $stmt = $pdo->prepare(
            $pdo->getAttribute(PDO::ATTR_DRIVER_NAME) === 'mysql'
                ? 'INSERT INTO parametres (cle, valeur) VALUES (:k, :v) ON DUPLICATE KEY UPDATE valeur = valeur'
                : 'INSERT OR IGNORE INTO parametres (cle, valeur) VALUES (:k, :v)'
        );
        foreach ($defaults as $k => $v) {
            $stmt->execute([':k' => $k, ':v' => $v]);
        }
    }

    public static function getSettings(PDO $pdo): array
    {
        $rows = $pdo->query('SELECT cle, valeur FROM parametres')->fetchAll(PDO::FETCH_KEY_PAIR);
        return array_merge([
            'association_nom' => 'Ahlou Suna',
            'association_sous_titre' => 'Association religieuse et sociale',
            'association_adresse' => 'Dakar, Sénégal',
            'association_telephone' => '',
            'nom_tresorier' => '',
            'nom_president' => '',
        ], $rows ?: []);
    }

    private static function seedDemoData(PDO $pdo, int $adminId): void
    {
        $now = date('Y-m-d H:i:s');

        // 24 membres réalistes (dont cotisants et non-cotisants pour illustrer le rapport)
        $membresData = [
            ['Aminata Sow', '77 000 00 01', 'Médina'],
            ['Fatou Ndiaye', '77 000 00 02', 'Plateau'],
            ['Awa Diallo', '77 000 00 03', 'Parcelles Assainies'],
            ['Moussa Ba', '77 000 00 04', 'Guédiawaye'],
            ['Ibrahima Sarr', '77 000 00 05', 'Pikine'],
            ['Mariama Fall', '77 000 00 06', 'Grand Yoff'],
            ['Ousmane Ndiaye', '77 000 00 07', 'Liberté 6'],
            ['Khady Seck', '77 000 00 08', 'HLM'],
            ['Cheikh Gueye', '77 000 00 09', 'Mermoz'],
            ['Seydou Faye', '77 000 00 10', 'Yoff'],
            ['Astou Mbaye', '77 000 00 11', 'Ouakam'],
            ['Mame Diarra Sy', '77 000 00 12', 'Sacré-Cœur'],
            ['Abdoulaye Diouf', '77 000 00 13', 'Fass'],
            ['Aissatou Cissé', '77 000 00 14', 'Point E'],
            ['Serigne Touba Gueye', '77 000 00 15', 'Médina'],
            ['Binta Sène', '77 000 00 16', 'Pikine'],
            ['Pape Moussa Niang', '77 000 00 17', 'Rufisque'],
            ['Dieynaba Kane', '77 000 00 18', 'Parcelles Assainies'],
            ['Mor Thiam', '77 000 00 19', 'Grand Yoff'],
            ['Rokhaya Kane', '77 000 00 20', 'Médina'],
            ['Babacar Diop', '77 000 00 21', 'Guédiawaye'],
            ['Ndeye Sall', '77 000 00 22', 'Plateau'],
            ['Modou Lo', '77 000 00 23', 'Yoff'],
            ['Coumba Sy', '77 000 00 24', 'Ouakam'],
        ];

        $membreIds = [];
        $stmtMembre = $pdo->prepare(
            'INSERT INTO membres (nom_complet, telephone, quartier, date_inscription, statut, created_at, updated_at)
             VALUES (:nom, :tel, :quartier, :date_inscr, :statut, :now, :now)'
        );
        foreach ($membresData as [$nom, $tel, $quartier]) {
            $stmtMembre->execute([
                ':nom' => $nom,
                ':tel' => $tel,
                ':quartier' => $quartier,
                ':date_inscr' => '2026-01-15',
                ':statut' => 'actif',
                ':now' => $now,
            ]);
            $membreIds[$nom] = (int) $pdo->lastInsertId();
        }

        // Collecte en cours
        $stmtCollecte = $pdo->prepare(
            'INSERT INTO collectes (nom, date_debut, date_fin, statut, note, objectif_fcfa, created_at, updated_at)
             VALUES (:nom, :d1, :d2, :statut, :note, :obj, :now, :now)'
        );
        $stmtCollecte->execute([
            ':nom' => 'Collecte Ramadan',
            ':d1' => '2027-03-01',
            ':d2' => '2027-03-30',
            ':statut' => 'ouverte',
            ':note' => 'Collecte annuelle pour les ndogou et paniers alimentaires du mois de Ramadan.',
            ':obj' => 1500000,
            ':now' => $now,
        ]);
        $collecteId = (int) $pdo->lastInsertId();

        // Versements réalistes (total : 1 250 000 FCFA — Espèces 520 000, Wave 480 000, Orange Money 250 000)
        $cotisationsData = [
            ['Awa Diallo', 25000, 'wave', 'W-48213907', '2027-03-20', '10:42:00'],
            ['Ibrahima Sarr', 10000, 'especes', '', '2027-03-20', '10:15:00'],
            ['Fatou Ndiaye', 50000, 'orange_money', 'OM-9018421', '2027-03-20', '09:58:00'],
            ['Aminata Sow', 100000, 'wave', 'W-77410233', '2027-03-19', '18:20:00'],
            ['Moussa Ba', 15000, 'especes', '', '2027-03-18', '16:10:00'],
            ['Mariama Fall', 45000, 'wave', 'W-77410299', '2027-03-17', '11:30:00'],
            ['Ousmane Ndiaye', 60000, 'especes', '', '2027-03-16', '14:05:00'],
            ['Khady Seck', 50000, 'orange_money', 'OM-9018110', '2027-03-15', '09:40:00'],
            ['Cheikh Gueye', 75000, 'especes', '', '2027-03-14', '15:25:00'],
            ['Seydou Faye', 80000, 'wave', 'W-66541208', '2027-03-13', '12:12:00'],
            ['Astou Mbaye', 40000, 'especes', '', '2027-03-12', '17:45:00'],
            ['Mame Diarra Sy', 90000, 'wave', 'W-66541102', '2027-03-11', '10:05:00'],
            ['Abdoulaye Diouf', 110000, 'especes', '', '2027-03-10', '16:35:00'],
            ['Aissatou Cissé', 70000, 'orange_money', 'OM-8841205', '2027-03-09', '13:18:00'],
            ['Serigne Touba Gueye', 120000, 'especes', '', '2027-03-08', '11:50:00'],
            ['Binta Sène', 80000, 'orange_money', 'OM-8841009', '2027-03-07', '10:22:00'],
            ['Pape Moussa Niang', 140000, 'wave', 'W-55129804', '2027-03-05', '15:00:00'],
            ['Dieynaba Kane', 90000, 'especes', '', '2027-03-03', '09:15:00'],
        ];
        // Vérification :
        // Espèces: 10+15+60+75+40+110+120+90 = 520 000
        // Wave: 25+100+45+80+90+140 = 480 000
        // OM: 50+50+70+80 = 250 000
        // Total = 1 250 000 FCFA !

        $stmtCot = $pdo->prepare(
            'INSERT INTO cotisations (collecte_id, membre_id, montant_fcfa, mode_paiement, reference_transaction, date_versement, heure_versement, annulee, created_at, updated_at)
             VALUES (:cid, :mid, :montant, :mode, :ref, :date_v, :heure_v, 0, :now, :now)'
        );
        foreach ($cotisationsData as [$nom, $montant, $mode, $ref, $dateV, $heureV]) {
            $stmtCot->execute([
                ':cid' => $collecteId,
                ':mid' => $membreIds[$nom],
                ':montant' => $montant,
                ':mode' => $mode,
                ':ref' => $ref ?: null,
                ':date_v' => $dateV,
                ':heure_v' => $heureV,
                ':now' => $now,
            ]);
        }

        // Événement en cours : Ziar annuel
        $stmtEvt = $pdo->prepare(
            'INSERT INTO evenements (nom, date_evenement, lieu, statut, note, created_at, updated_at)
             VALUES (:nom, :d, :lieu, :statut, :note, :now, :now)'
        );
        $stmtEvt->execute([
            ':nom' => 'Ziar annuel',
            ':d' => '2027-04-12',
            ':lieu' => 'Siège Ahlou Suna · Médina, Dakar',
            ':statut' => 'ouvert',
            ':note' => 'Ziar annuel et conférence religieuse avec repas communautaire.',
            ':now' => $now,
        ]);
        $evtId = (int) $pdo->lastInsertId();

        // Soutiens en argent (total : 410 000 FCFA) + dons en nature séparés
        $stmtSoutien = $pdo->prepare(
            'INSERT INTO soutiens (evenement_id, nom_donateur, anonyme, est_membre, membre_id, telephone, type_soutien, montant_fcfa, nature_don, quantite, valeur_estimee_fcfa, mode_paiement, reference_transaction, date_soutien, heure_soutien, annule, created_at, updated_at)
             VALUES (:eid, :nom, :anon, :est_m, :mid, :tel, :type, :montant, :nature, :qte, :val_est, :mode, :ref, :d, :h, 0, :now, :now)'
        );

        $soutiensArgent = [
            ['Cheikh Gueye', 0, 1, $membreIds['Cheikh Gueye'], '77 000 00 09', 50000, 'especes', null, '2027-04-12', '09:30:00'],
            ['El Hadji Malick Touré', 0, 0, null, '77 111 22 33', 100000, 'wave', 'W-99201144', '2027-04-12', '10:05:00'],
            ['', 1, 0, null, null, 75000, 'especes', null, '2027-04-12', '10:40:00'],
            ['Fatou Ndiaye', 0, 1, $membreIds['Fatou Ndiaye'], '77 000 00 02', 60000, 'orange_money', 'OM-7712044', '2027-04-12', '11:12:00'],
            ['Mamadou Lamine Dieng', 0, 0, null, '78 333 44 55', 125000, 'wave', 'W-99201888', '2027-04-12', '11:50:00'],
        ];
        foreach ($soutiensArgent as [$nom, $anon, $estM, $mid, $tel, $montant, $mode, $ref, $d, $h]) {
            $stmtSoutien->execute([
                ':eid' => $evtId, ':nom' => $nom, ':anon' => $anon, ':est_m' => $estM,
                ':mid' => $mid, ':tel' => $tel, ':type' => 'argent', ':montant' => $montant,
                ':nature' => null, ':qte' => null, ':val_est' => null,
                ':mode' => $mode, ':ref' => $ref, ':d' => $d, ':h' => $h, ':now' => $now,
            ]);
        }

        // Dons en nature (exclus du total FCFA argent)
        $soutiensNature = [
            ['Aminata Sow', 0, 1, $membreIds['Aminata Sow'], '77 000 00 01', 'Riz parfumé (sacs de 50 kg)', '4 sacs', 96000, '2027-04-12', '08:45:00'],
            ['Boulangerie Al Baraka', 0, 0, null, '77 555 66 77', 'Mouton', '2 moutons', 220000, '2027-04-12', '09:15:00'],
            ['', 1, 0, null, null, 'Packs d’eau minérale', '15 packs', null, '2027-04-12', '10:20:00'],
        ];
        foreach ($soutiensNature as [$nom, $anon, $estM, $mid, $tel, $nature, $qte, $valEst, $d, $h]) {
            $stmtSoutien->execute([
                ':eid' => $evtId, ':nom' => $nom, ':anon' => $anon, ':est_m' => $estM,
                ':mid' => $mid, ':tel' => $tel, ':type' => 'nature', ':montant' => null,
                ':nature' => $nature, ':qte' => $qte, ':val_est' => $valEst,
                ':mode' => null, ':ref' => null, ':d' => $d, ':h' => $h, ':now' => $now,
            ]);
        }

        AuditLogger::log(
            $pdo,
            $adminId,
            'creation',
            'systeme',
            null,
            'Initialisation de la base avec données de démonstration Ahlou Suna',
            null,
            ['collecte' => 'Collecte Ramadan', 'evenement' => 'Ziar annuel', 'membres' => count($membresData)]
        );
    }
}
