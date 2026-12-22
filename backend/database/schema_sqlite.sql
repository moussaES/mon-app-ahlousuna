-- Schéma SQLite — Miroir autonome pour développement/test sans MySQL

CREATE TABLE IF NOT EXISTS utilisateurs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    identifiant TEXT NOT NULL UNIQUE,
    nom_complet TEXT NOT NULL,
    mot_de_passe TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'tresorier',
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS sessions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    utilisateur_id INTEGER NOT NULL,
    token_hash TEXT NOT NULL UNIQUE,
    device_info TEXT NULL,
    expires_at TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    FOREIGN KEY (utilisateur_id) REFERENCES utilisateurs(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS parametres (
    cle TEXT PRIMARY KEY,
    valeur TEXT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS membres (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom_complet TEXT NOT NULL,
    telephone TEXT NOT NULL DEFAULT '',
    quartier TEXT NOT NULL DEFAULT '',
    type_membre TEXT NOT NULL DEFAULT 'simple' CHECK(type_membre IN ('bureau', 'simple')),
    role_bureau TEXT NULL,
    date_inscription TEXT NOT NULL,
    statut TEXT NOT NULL DEFAULT 'actif' CHECK(statut IN ('actif', 'archive')),
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS collectes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL,
    date_debut TEXT NOT NULL,
    date_fin TEXT NOT NULL,
    statut TEXT NOT NULL DEFAULT 'ouverte' CHECK(statut IN ('ouverte', 'cloturee')),
    note TEXT NULL,
    objectif_fcfa INTEGER NULL,
    cloturee_at TEXT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS cotisations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    collecte_id INTEGER NOT NULL,
    membre_id INTEGER NOT NULL,
    montant_fcfa INTEGER NOT NULL,
    mode_paiement TEXT NOT NULL CHECK(mode_paiement IN ('especes', 'wave', 'orange_money')),
    reference_transaction TEXT NULL,
    date_versement TEXT NOT NULL,
    heure_versement TEXT NULL,
    note TEXT NULL,
    annulee INTEGER NOT NULL DEFAULT 0,
    motif_annulation TEXT NULL,
    annulee_at TEXT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    FOREIGN KEY (collecte_id) REFERENCES collectes(id),
    FOREIGN KEY (membre_id) REFERENCES membres(id)
);

CREATE TABLE IF NOT EXISTS evenements (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nom TEXT NOT NULL,
    date_evenement TEXT NOT NULL,
    lieu TEXT NOT NULL DEFAULT '',
    statut TEXT NOT NULL DEFAULT 'ouvert' CHECK(statut IN ('ouvert', 'cloture')),
    note TEXT NULL,
    cloture_at TEXT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);

CREATE TABLE IF NOT EXISTS soutiens (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    evenement_id INTEGER NOT NULL,
    nom_donateur TEXT NOT NULL DEFAULT '',
    anonyme INTEGER NOT NULL DEFAULT 0,
    est_membre INTEGER NOT NULL DEFAULT 0,
    membre_id INTEGER NULL,
    telephone TEXT NULL,
    type_soutien TEXT NOT NULL DEFAULT 'argent' CHECK(type_soutien IN ('argent', 'nature')),
    montant_fcfa INTEGER NULL,
    nature_don TEXT NULL,
    quantite TEXT NULL,
    valeur_estimee_fcfa INTEGER NULL,
    mode_paiement TEXT NULL CHECK(mode_paiement IS NULL OR mode_paiement IN ('especes', 'wave', 'orange_money')),
    reference_transaction TEXT NULL,
    date_soutien TEXT NOT NULL,
    heure_soutien TEXT NULL,
    note TEXT NULL,
    annule INTEGER NOT NULL DEFAULT 0,
    motif_annulation TEXT NULL,
    annule_at TEXT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    FOREIGN KEY (evenement_id) REFERENCES evenements(id),
    FOREIGN KEY (membre_id) REFERENCES membres(id)
);

CREATE TABLE IF NOT EXISTS journal (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    utilisateur_id INTEGER NULL,
    action TEXT NOT NULL,
    entite TEXT NOT NULL,
    entite_id INTEGER NULL,
    resume TEXT NOT NULL DEFAULT '',
    detail_avant TEXT NULL,
    detail_apres TEXT NULL,
    created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
);
