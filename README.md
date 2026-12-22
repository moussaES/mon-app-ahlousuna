# Application de gestion — Ahlou Suna

Solution complète réalisée conformément au *Cahier des charges Ahlou Suna* et aux 6 maquettes officielles :

1. **`backend/` — API REST PHP 8.2 + MySQL (avec repli SQLite automatique) + DomPDF**
2. **`frontend/` — Application Web responsive HTML5 / CSS3 / JavaScript (ES Modules, PWA)**
3. **`mobile/` — Application mobile Flutter (Android, iOS, Web)**

---

## Identifiants administrateur (Trésorier) par défaut

- **Identifiant :** `tresorier`
- **Mot de passe :** `AhlouSuna2026!`

> Modifiez ce mot de passe dès la première connexion depuis l’écran **Profil & Paramètres**.

---

## 1. Démarrer le Backend PHP & le Frontend JS (XAMPP)

1. Démarrez **Apache** (et optionnellement **MySQL**) dans le panneau de contrôle XAMPP.
   - Si **MySQL** est démarré, le backend crée automatiquement la base `ahlou_suna` et ses tables à partir de [`backend/database/schema_mysql.sql`](backend/database/schema_mysql.sql).
   - Si **MySQL** n’est pas démarré, le backend bascule automatiquement sur **SQLite** (`backend/database/ahlou_suna.sqlite`) pour fonctionner immédiatement.
   - Pour forcer MySQL en production, définissez `AHLOU_DB_DRIVER=mysql` ou modifiez `db_driver` dans `backend/config/config.php`.
2. Ouvrez votre navigateur à l’adresse :
   ```
   http://localhost/ahlou%20suna/frontend/
   ```
3. Les **PDF A4** (Fiche des cotisations, Rapport de clôture, Fiche des soutiens, Rapport d’événement) sont générés côté serveur avec **DomPDF** (`backend/vendor/dompdf/dompdf`).

### Démarrage rapide sans Apache (serveur PHP intégré)

```powershell
cd "c:\xampp\htdocs\ahlou suna"
php -S 127.0.0.1:8080
```
Puis ouvrez `http://127.0.0.1:8080/frontend/`.

---

## 2. Démarrer l’application mobile Flutter (`mobile/`)

```powershell
cd "c:\xampp\htdocs\ahlou suna\mobile"
flutter pub get
flutter run
```

### URL de l’API backend dans l’application mobile

Depuis l’écran de connexion (icône paramètres) ou **Profil & Paramètres**, configurez l’URL du serveur PHP :

- **Émulateur Android (XAMPP sur PC)** : `http://10.0.2.2/ahlou%20suna/backend/api.php`
- **Téléphone physique (même Wi-Fi)** : `http://<IP_LOCALE_PC>/ahlou%20suna/backend/api.php`
- **Flutter Web / Desktop** : `http://localhost/ahlou%20suna/backend/api.php`

---

## Fonctionnalités implémentées (Version 1 + relance)

- **Connexion sécurisée** : compte trésorier unique, mot de passe chiffré (`bcrypt`), sessions token avec expiration, changement de mot de passe.
- **Tableau de bord (Accueil)** : collecte en cours (total FCFA, nombre de cotisations, nombre de membres), événement en cours (total argent, nombre de soutiens), derniers versements, raccourcis `+ Cotisation` et `+ Soutien`.
- **Membres** : ajout, modification, recherche fluide, archivage / réactivation (aucune suppression destructive), historique des cotisations.
- **Collectes & Cotisations** : création, consultation avec répartition **Espèces / Wave / Orange Money**, saisie rapide (< 30 s) avec « Enregistrer et en saisir une autre », modification et annulation logique tracée, clôture / réouverture, liste des membres n’ayant pas cotisé avec **relance Appel & WhatsApp**.
- **Événements & Soutiens** : création, clôture / réouverture, soutiens **en argent** (Espèces, Wave, Orange Money) et **dons en nature** séparés (nature, quantité, valeur estimée facultative, exclus du total en FCFA), donateurs membres, non-membres ou anonymes.
- **Documents PDF A4 officiels (DomPDF)** :
  - *Fiche des cotisations* / *Fiche des soutiens* (montant en lettres en français, dons en nature séparés, signatures Trésorier / Président, mention officielle et pagination `Page X / Y`).
  - *Rapport de clôture* (KPIs, barre et tableau de répartition par mode de paiement, liste des non-cotisants, liste complète triée par date, signatures).
- **Traçabilité & Sauvegarde** : journal complet des actions (création, modification, annulation, clôture, réouverture, connexion, sauvegarde) et téléchargement de sauvegarde en **SQL** ou **JSON**.
