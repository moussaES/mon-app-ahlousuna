-- Schéma MySQL — Application de gestion Ahlou Suna
-- Compatible MySQL 5.7+ / MariaDB 10.3+ (XAMPP et hébergement mutualisé)

CREATE DATABASE IF NOT EXISTS `ahlou_suna` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `ahlou_suna`;

CREATE TABLE IF NOT EXISTS `utilisateurs` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `identifiant` VARCHAR(60) NOT NULL UNIQUE,
    `nom_complet` VARCHAR(120) NOT NULL,
    `mot_de_passe` VARCHAR(255) NOT NULL,
    `role` VARCHAR(30) NOT NULL DEFAULT 'tresorier',
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sessions` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `utilisateur_id` INT UNSIGNED NOT NULL,
    `token_hash` CHAR(64) NOT NULL UNIQUE,
    `device_info` VARCHAR(190) NULL,
    `expires_at` DATETIME NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_sessions_expires` (`expires_at`),
    CONSTRAINT `fk_sessions_user` FOREIGN KEY (`utilisateur_id`) REFERENCES `utilisateurs`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `parametres` (
    `cle` VARCHAR(80) PRIMARY KEY,
    `valeur` TEXT NULL,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `membres` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `nom_complet` VARCHAR(150) NOT NULL,
    `telephone` VARCHAR(40) NOT NULL DEFAULT '',
    `quartier` VARCHAR(120) NOT NULL DEFAULT '',
    `date_inscription` DATE NOT NULL,
    `statut` ENUM('actif', 'archive') NOT NULL DEFAULT 'actif',
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_membres_statut` (`statut`),
    INDEX `idx_membres_nom` (`nom_complet`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `collectes` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `nom` VARCHAR(150) NOT NULL,
    `date_debut` DATE NOT NULL,
    `date_fin` DATE NOT NULL,
    `statut` ENUM('ouverte', 'cloturee') NOT NULL DEFAULT 'ouverte',
    `note` TEXT NULL,
    `objectif_fcfa` BIGINT UNSIGNED NULL,
    `cloturee_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_collectes_statut` (`statut`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `cotisations` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `collecte_id` INT UNSIGNED NOT NULL,
    `membre_id` INT UNSIGNED NOT NULL,
    `montant_fcfa` BIGINT UNSIGNED NOT NULL,
    `mode_paiement` ENUM('especes', 'wave', 'orange_money') NOT NULL,
    `reference_transaction` VARCHAR(120) NULL,
    `date_versement` DATE NOT NULL,
    `heure_versement` TIME NULL,
    `note` VARCHAR(255) NULL,
    `annulee` TINYINT(1) NOT NULL DEFAULT 0,
    `motif_annulation` VARCHAR(255) NULL,
    `annulee_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_cotisations_collecte` (`collecte_id`, `annulee`),
    INDEX `idx_cotisations_membre` (`membre_id`),
    INDEX `idx_cotisations_date` (`date_versement`),
    CONSTRAINT `fk_cotisations_collecte` FOREIGN KEY (`collecte_id`) REFERENCES `collectes`(`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_cotisations_membre` FOREIGN KEY (`membre_id`) REFERENCES `membres`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `evenements` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `nom` VARCHAR(150) NOT NULL,
    `date_evenement` DATE NOT NULL,
    `lieu` VARCHAR(180) NOT NULL DEFAULT '',
    `statut` ENUM('ouvert', 'cloture') NOT NULL DEFAULT 'ouvert',
    `note` TEXT NULL,
    `cloture_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_evenements_statut` (`statut`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `soutiens` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `evenement_id` INT UNSIGNED NOT NULL,
    `nom_donateur` VARCHAR(150) NOT NULL DEFAULT '',
    `anonyme` TINYINT(1) NOT NULL DEFAULT 0,
    `est_membre` TINYINT(1) NOT NULL DEFAULT 0,
    `membre_id` INT UNSIGNED NULL,
    `telephone` VARCHAR(40) NULL,
    `type_soutien` ENUM('argent', 'nature') NOT NULL DEFAULT 'argent',
    `montant_fcfa` BIGINT UNSIGNED NULL,
    `nature_don` VARCHAR(180) NULL,
    `quantite` VARCHAR(80) NULL,
    `valeur_estimee_fcfa` BIGINT UNSIGNED NULL,
    `mode_paiement` ENUM('especes', 'wave', 'orange_money') NULL,
    `reference_transaction` VARCHAR(120) NULL,
    `date_soutien` DATE NOT NULL,
    `heure_soutien` TIME NULL,
    `note` VARCHAR(255) NULL,
    `annule` TINYINT(1) NOT NULL DEFAULT 0,
    `motif_annulation` VARCHAR(255) NULL,
    `annule_at` DATETIME NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_soutiens_evenement` (`evenement_id`, `annule`, `type_soutien`),
    INDEX `idx_soutiens_date` (`date_soutien`),
    CONSTRAINT `fk_soutiens_evenement` FOREIGN KEY (`evenement_id`) REFERENCES `evenements`(`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_soutiens_membre` FOREIGN KEY (`membre_id`) REFERENCES `membres`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `journal` (
    `id` INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    `utilisateur_id` INT UNSIGNED NULL,
    `action` VARCHAR(40) NOT NULL,
    `entite` VARCHAR(50) NOT NULL,
    `entite_id` INT UNSIGNED NULL,
    `resume` VARCHAR(255) NOT NULL DEFAULT '',
    `detail_avant` LONGTEXT NULL,
    `detail_apres` LONGTEXT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_journal_created` (`created_at`),
    INDEX `idx_journal_entite` (`entite`, `entite_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- =========================================================
-- Données initiales (compte trésorier + paramètres + démo)
-- Identifiant : tresorier | Mot de passe : AhlouSuna2026!
-- =========================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- Table : utilisateurs (1 lignes)
INSERT IGNORE INTO `utilisateurs` (`id`, `identifiant`, `nom_complet`, `mot_de_passe`, `role`, `created_at`, `updated_at`) VALUES (1, 'tresorier', 'Trésorier Ahlou Suna', '$2y$10$6Rm6013gI75sVW91HkChVuf9zNvbEphixmLhGC9wX2/c4fp1WYUpG', 'tresorier', '2026-12-20 23:02:47', '2026-12-20 23:02:47');

-- Table : parametres (6 lignes)
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('association_nom', 'Ahlou Suna', '2026-12-20 23:02:48');
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('association_sous_titre', 'Association religieuse et sociale', '2026-12-20 23:02:48');
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('association_adresse', 'Dakar, Sénégal', '2026-12-20 23:02:48');
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('association_telephone', '+221 77 000 00 00', '2026-12-20 23:02:48');
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('nom_tresorier', '', '2026-12-20 23:02:48');
INSERT IGNORE INTO `parametres` (`cle`, `valeur`, `updated_at`) VALUES ('nom_president', '', '2026-12-20 23:02:48');

-- Table : membres (24 lignes)
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (1, 'Aminata Sow', '77 000 00 01', 'Médina', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (2, 'Fatou Ndiaye', '77 000 00 02', 'Plateau', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (3, 'Awa Diallo', '77 000 00 03', 'Parcelles Assainies', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (4, 'Moussa Ba', '77 000 00 04', 'Guédiawaye', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (5, 'Ibrahima Sarr', '77 000 00 05', 'Pikine', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (6, 'Mariama Fall', '77 000 00 06', 'Grand Yoff', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (7, 'Ousmane Ndiaye', '77 000 00 07', 'Liberté 6', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (8, 'Khady Seck', '77 000 00 08', 'HLM', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (9, 'Cheikh Gueye', '77 000 00 09', 'Mermoz', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (10, 'Seydou Faye', '77 000 00 10', 'Yoff', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (11, 'Astou Mbaye', '77 000 00 11', 'Ouakam', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (12, 'Mame Diarra Sy', '77 000 00 12', 'Sacré-Cœur', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (13, 'Abdoulaye Diouf', '77 000 00 13', 'Fass', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (14, 'Aissatou Cissé', '77 000 00 14', 'Point E', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (15, 'Serigne Touba Gueye', '77 000 00 15', 'Médina', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (16, 'Binta Sène', '77 000 00 16', 'Pikine', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (17, 'Pape Moussa Niang', '77 000 00 17', 'Rufisque', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (18, 'Dieynaba Kane', '77 000 00 18', 'Parcelles Assainies', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (19, 'Mor Thiam', '77 000 00 19', 'Grand Yoff', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (20, 'Rokhaya Kane', '77 000 00 20', 'Médina', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (21, 'Babacar Diop', '77 000 00 21', 'Guédiawaye', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (22, 'Ndeye Sall', '77 000 00 22', 'Plateau', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (23, 'Modou Lo', '77 000 00 23', 'Yoff', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `membres` (`id`, `nom_complet`, `telephone`, `quartier`, `date_inscription`, `statut`, `created_at`, `updated_at`) VALUES (24, 'Coumba Sy', '77 000 00 24', 'Ouakam', '2026-01-15', 'actif', '2026-12-20 23:02:48', '2026-12-20 23:02:48');

-- Table : collectes (1 lignes)
INSERT IGNORE INTO `collectes` (`id`, `nom`, `date_debut`, `date_fin`, `statut`, `note`, `objectif_fcfa`, `cloturee_at`, `created_at`, `updated_at`) VALUES (1, 'Collecte Ramadan', '2027-03-01', '2027-03-30', 'ouverte', 'Collecte annuelle pour les ndogou et paniers alimentaires du mois de Ramadan.', 1500000, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');

-- Table : cotisations (18 lignes)
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (1, 1, 3, 25000, 'wave', 'W-48213907', '2027-03-20', '10:42:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (2, 1, 5, 10000, 'especes', NULL, '2027-03-20', '10:15:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (3, 1, 2, 50000, 'orange_money', 'OM-9018421', '2027-03-20', '09:58:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (4, 1, 1, 100000, 'wave', 'W-77410233', '2027-03-19', '18:20:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (5, 1, 4, 15000, 'especes', NULL, '2027-03-18', '16:10:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (6, 1, 6, 45000, 'wave', 'W-77410299', '2027-03-17', '11:30:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (7, 1, 7, 60000, 'especes', NULL, '2027-03-16', '14:05:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (8, 1, 8, 50000, 'orange_money', 'OM-9018110', '2027-03-15', '09:40:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (9, 1, 9, 75000, 'especes', NULL, '2027-03-14', '15:25:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (10, 1, 10, 80000, 'wave', 'W-66541208', '2027-03-13', '12:12:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (11, 1, 11, 40000, 'especes', NULL, '2027-03-12', '17:45:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (12, 1, 12, 90000, 'wave', 'W-66541102', '2027-03-11', '10:05:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (13, 1, 13, 110000, 'especes', NULL, '2027-03-10', '16:35:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (14, 1, 14, 70000, 'orange_money', 'OM-8841205', '2027-03-09', '13:18:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (15, 1, 15, 120000, 'especes', NULL, '2027-03-08', '11:50:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (16, 1, 16, 80000, 'orange_money', 'OM-8841009', '2027-03-07', '10:22:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (17, 1, 17, 140000, 'wave', 'W-55129804', '2027-03-05', '15:00:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `cotisations` (`id`, `collecte_id`, `membre_id`, `montant_fcfa`, `mode_paiement`, `reference_transaction`, `date_versement`, `heure_versement`, `note`, `annulee`, `motif_annulation`, `annulee_at`, `created_at`, `updated_at`) VALUES (18, 1, 18, 90000, 'especes', NULL, '2027-03-03', '09:15:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');

-- Table : evenements (1 lignes)
INSERT IGNORE INTO `evenements` (`id`, `nom`, `date_evenement`, `lieu`, `statut`, `note`, `cloture_at`, `created_at`, `updated_at`) VALUES (1, 'Ziar annuel', '2027-04-12', 'Siège Ahlou Suna · Médina, Dakar', 'ouvert', 'Ziar annuel et conférence religieuse avec repas communautaire.', NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');

-- Table : soutiens (8 lignes)
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (1, 1, 'Cheikh Gueye', 0, 1, 9, '77 000 00 09', 'argent', 50000, NULL, NULL, NULL, 'especes', NULL, '2027-04-12', '09:30:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (2, 1, 'El Hadji Malick Touré', 0, 0, NULL, '77 111 22 33', 'argent', 100000, NULL, NULL, NULL, 'wave', 'W-99201144', '2027-04-12', '10:05:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (3, 1, '', 1, 0, NULL, NULL, 'argent', 75000, NULL, NULL, NULL, 'especes', NULL, '2027-04-12', '10:40:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (4, 1, 'Fatou Ndiaye', 0, 1, 2, '77 000 00 02', 'argent', 60000, NULL, NULL, NULL, 'orange_money', 'OM-7712044', '2027-04-12', '11:12:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (5, 1, 'Mamadou Lamine Dieng', 0, 0, NULL, '78 333 44 55', 'argent', 125000, NULL, NULL, NULL, 'wave', 'W-99201888', '2027-04-12', '11:50:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (6, 1, 'Aminata Sow', 0, 1, 1, '77 000 00 01', 'nature', NULL, 'Riz parfumé (sacs de 50 kg)', '4 sacs', 96000, NULL, NULL, '2027-04-12', '08:45:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (7, 1, 'Boulangerie Al Baraka', 0, 0, NULL, '77 555 66 77', 'nature', NULL, 'Mouton', '2 moutons', 220000, NULL, NULL, '2027-04-12', '09:15:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');
INSERT IGNORE INTO `soutiens` (`id`, `evenement_id`, `nom_donateur`, `anonyme`, `est_membre`, `membre_id`, `telephone`, `type_soutien`, `montant_fcfa`, `nature_don`, `quantite`, `valeur_estimee_fcfa`, `mode_paiement`, `reference_transaction`, `date_soutien`, `heure_soutien`, `note`, `annule`, `motif_annulation`, `annule_at`, `created_at`, `updated_at`) VALUES (8, 1, '', 1, 0, NULL, NULL, 'nature', NULL, 'Packs d’eau minérale', '15 packs', NULL, NULL, NULL, '2027-04-12', '10:20:00', NULL, 0, NULL, NULL, '2026-12-20 23:02:48', '2026-12-20 23:02:48');

-- Table : journal (2 lignes)
INSERT IGNORE INTO `journal` (`id`, `utilisateur_id`, `action`, `entite`, `entite_id`, `resume`, `detail_avant`, `detail_apres`, `created_at`) VALUES (1, 6, 'creation', 'systeme', NULL, 'Initialisation de la base avec données de démonstration Ahlou Suna', NULL, '{"collecte":"Collecte Ramadan","evenement":"Ziar annuel","membres":24}', '2026-12-20 23:02:48');
INSERT IGNORE INTO `journal` (`id`, `utilisateur_id`, `action`, `entite`, `entite_id`, `resume`, `detail_avant`, `detail_apres`, `created_at`) VALUES (2, 1, 'connexion', 'utilisateur', 1, 'Connexion du trésorier (Mozilla/5.0 (Windows NT; Windows NT 10.0; fr-FR) W)', NULL, NULL, '2026-12-20 23:02:51');

SET FOREIGN_KEY_CHECKS = 1;
