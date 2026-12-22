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
    `type_membre` ENUM('bureau', 'simple') NOT NULL DEFAULT 'simple',
    `role_bureau` VARCHAR(100) NULL,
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
