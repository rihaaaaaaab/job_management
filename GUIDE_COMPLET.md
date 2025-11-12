# Guide Complet - Application Laravel avec Docker et Oracle

Ce document regroupe toutes les informations nécessaires pour configurer, tester et utiliser l'application Laravel avec PHP 8.4.2 et Oracle Database.

---

## Table des Matières

1. [Configuration Docker](#1-configuration-docker)
2. [Guide de Test de Connexion à la Base de Données](#2-guide-de-test-de-connexion-à-la-base-de-données)

---

# 1. Configuration Docker

Ce guide vous aidera à configurer et exécuter l'application Laravel avec PHP 8.4.2 et Oracle Database en utilisant Docker.

## Prérequis

- Docker Desktop installé (Windows/Mac) ou Docker Engine (Linux)
- Docker Compose v2 ou ultérieur
- Au moins 8 Go de RAM alloués à Docker
- Au moins 20 Go d'espace disque libre

## Démarrage Rapide

### 1. Cloner le dépôt et naviguer vers le répertoire du projet

### 2. Copier le fichier d'environnement
```bash
cp .env.example .env
```

### 3. Construire et démarrer les conteneurs
```bash
docker-compose up -d --build
```

Cela va :
- Construire le conteneur d'application PHP 8.4.2 avec l'extension Oracle OCI8
- Télécharger et démarrer le conteneur Oracle Database Free
- Démarrer le serveur web Nginx
- Démarrer le worker de files d'attente

### 4. Attendre l'initialisation d'Oracle Database (première fois uniquement, prend 5-10 minutes)
```bash
docker-compose logs -f oracle
```
Attendez de voir "DATABASE IS READY TO USE!"

### 5. Générer la clé d'application
```bash
docker-compose exec app php artisan key:generate
```

### 6. Exécuter les migrations de base de données
```bash
docker-compose exec app php artisan migrate
```

### 7. Accéder à l'application
- Application : http://localhost:8000
- Oracle Enterprise Manager : http://localhost:5500/em

## Informations sur les Conteneurs

### Services

- **app** : PHP 8.4.2-FPM avec l'application Laravel
- **nginx** : Serveur web Nginx (port 8000)
- **oracle** : Oracle Database 23c Free (ports 1521, 5500)
- **queue** : Worker de file d'attente Laravel (traite les tâches en arrière-plan depuis la base de données)

### Identifiants Oracle Database

- **Mot de passe système** : `OraclePassword123`
- **Utilisateur application** : `laravel`
- **Mot de passe application** : `laravel_password`
- **Base de données** : `FREEPDB1` (Pluggable Database)
- **Chaîne de connexion** : `oracle:1521/FREEPDB1`

### Worker de File d'Attente

Le service **queue** exécute le worker de file d'attente de Laravel pour traiter les tâches en arrière-plan :
- **Ce qu'il fait** : Traite les jobs depuis la table `jobs` dans votre base de données
- **Cas d'utilisation** : Emails, notifications, traitement de fichiers, tâches en arrière-plan
- **Commande** : `php artisan queue:work --tries=3 --timeout=90`
- **Redémarrage automatique** : Configuré avec `restart: unless-stopped`

Si vous n'utilisez pas les files d'attente Laravel, vous pouvez supprimer ce service du fichier `docker-compose.yml`.

## Test de la Connexion à la Base de Données

### Test Rapide
```bash
# Tester la connexion à la base de données (test complet)
make test-db

# Ou manuellement :
docker-compose exec app php test-db-connection.php
```

### Vérifier les Extensions PHP
```bash
# Vérifier que OCI8 et PDO_OCI sont chargés
make test-extensions

# Ou manuellement :
docker-compose exec app php -m | grep -E "oci8|pdo_oci"
```

### Vérifier le Statut d'Oracle Database
```bash
# Vérifier si Oracle est prêt
make db-status

# Ou manuellement :
docker-compose exec oracle healthcheck.sh
```

### Test avec Laravel Tinker
```bash
docker-compose exec app php artisan tinker
```

Ensuite dans Tinker :
```php
// Tester la connexion à la base de données
DB::connection()->getPdo();

// Exécuter une requête de test
DB::select('SELECT * FROM DUAL');

// Obtenir l'utilisateur actuel de la base de données
DB::select('SELECT USER FROM DUAL');

// Vérifier si la table migrations existe
Schema::hasTable('migrations');
```

## Commandes Courantes

### Démarrer les conteneurs
```bash
docker-compose up -d
```

### Arrêter les conteneurs
```bash
docker-compose down
```

### Afficher les logs
```bash
# Tous les conteneurs
docker-compose logs -f

# Conteneur spécifique
docker-compose logs -f app
docker-compose logs -f oracle
docker-compose logs -f nginx
```

### Exécuter des commandes dans les conteneurs
```bash
# Exécuter des commandes artisan
docker-compose exec app php artisan migrate
docker-compose exec app php artisan tinker

# Accéder au shell bash
docker-compose exec app bash

# Exécuter composer
docker-compose exec app composer install
docker-compose exec app composer update

# Exécuter npm
docker-compose exec app npm install
docker-compose exec app npm run build
```

### Reconstruire les conteneurs
```bash
docker-compose down
docker-compose up -d --build
```

### Vider les caches
```bash
docker-compose exec app php artisan cache:clear
docker-compose exec app php artisan config:clear
docker-compose exec app php artisan route:clear
docker-compose exec app php artisan view:clear
```

## Gestion d'Oracle Database

### Se connecter à Oracle Database
```bash
docker-compose exec oracle sqlplus laravel/laravel_password@FREEPDB1
```

### Se connecter en tant qu'utilisateur SYSTEM
```bash
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1
```

### Vérifier le statut d'Oracle Database
```bash
docker-compose exec oracle healthcheck.sh
```

## Dépannage

### Oracle Database ne démarre pas
- Assurez-vous d'avoir au moins 8 Go de RAM alloués à Docker
- Vérifiez les logs : `docker-compose logs oracle`
- Oracle prend 5-10 minutes pour s'initialiser lors de la première exécution

### Problèmes de permissions
```bash
# Corriger les permissions de storage
docker-compose exec app chmod -R 775 storage bootstrap/cache
docker-compose exec app chown -R www-data:www-data storage bootstrap/cache
```

### Nettoyer et reconstruire
```bash
# Tout supprimer et recommencer
docker-compose down -v
docker-compose up -d --build
```

### Problèmes de connexion OCI8
Vérifiez que l'extension Oracle est chargée :
```bash
docker-compose exec app php -m | grep oci
```

Devrait afficher :
- oci8
- pdo_oci

## Flux de Travail de Développement

### Installer les dépendances
```bash
# Dépendances PHP
docker-compose exec app composer install

# Dépendances Node
docker-compose exec app npm install
```

### Exécuter les migrations
```bash
docker-compose exec app php artisan migrate
```

### Exécuter les seeders
```bash
docker-compose exec app php artisan db:seed
```

### Exécuter les tests
```bash
docker-compose exec app php artisan test
```

### Construire les assets frontend
```bash
# Développement
docker-compose exec app npm run dev

# Production
docker-compose exec app npm run build
```

## Persistance des Données

- Les données d'Oracle database sont persistées dans un volume Docker nommé `oracle_data`
- Le code de l'application est monté depuis votre répertoire local
- Les modifications du code sont reflétées immédiatement (pas besoin de reconstruire)

## Arrêt et Suppression

### Arrêter les conteneurs (conserver les données)
```bash
docker-compose down
```

### Arrêter les conteneurs et supprimer les volumes (supprimer toutes les données)
```bash
docker-compose down -v
```

## Notes

- Le conteneur Oracle Database nécessite des ressources importantes (minimum 2 Go de RAM)
- Le premier démarrage prend 5-10 minutes pendant l'initialisation d'Oracle
- Les données de la base de données persistent lors des redémarrages de conteneurs
- Le code de l'application est monté en volume pour l'édition en direct

---

# 2. Guide de Test de Connexion à la Base de Données

## Comprendre le Service de File d'Attente

### Qu'est-ce que le Service de File d'Attente ?

Le service **queue** dans votre configuration Docker est un conteneur dédié qui exécute le worker de file d'attente de Laravel. C'est comme avoir un worker séparé qui gère les tâches en arrière-plan pendant que votre application principale sert les requêtes web.

```yaml
queue:
  command: php artisan queue:work --tries=3 --timeout=90
```

### Comment Ça Fonctionne

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│ Utilisateur │────▶│  App (Nginx) │────▶│   Oracle    │
│ Navigateur  │     │  + PHP-FPM   │     │  Database   │
└─────────────┘     └──────────────┘     └─────────────┘
                            │                     ▲
                            │ Ajoute des Jobs     │
                            ▼                     │
                    ┌──────────────┐              │
                    │    Queue     │──────────────┘
                    │   Worker     │  Traite les Jobs
                    └──────────────┘
```

### Quand En Avez-Vous Besoin ?

**Vous AVEZ BESOIN du service queue si votre application :**
- Envoie des emails (réinitialisation de mot de passe, notifications)
- Traite des fichiers téléchargés
- Génère des rapports ou des PDF
- Fait des appels API vers des services externes
- Effectue des calculs lourds
- Envoie des notifications

**Vous N'EN AVEZ PAS BESOIN si :**
- Votre application est simple CRUD (Créer, Lire, Mettre à jour, Supprimer)
- Toutes les opérations sont synchrones
- Vous ne dispatchez aucun job Laravel

### Comment Vérifier Si Vous Utilisez les Files d'Attente

```bash
# Rechercher l'utilisation des files d'attente dans votre code
docker-compose exec app grep -r "dispatch\|Mail::queue\|->queue()" app/

# Vérifier si la table jobs existe
docker-compose exec app php artisan tinker
>>> Schema::hasTable('jobs');
```

### Commandes du Service Queue

| Commande | Description |
|---------|-------------|
| `--tries=3` | Réessayer les jobs échoués 3 fois avant d'abandonner |
| `--timeout=90` | Tuer les jobs s'exécutant plus de 90 secondes |
| `queue:work` | Traiter les jobs en continu (reste en cours d'exécution) |

### Gérer la File d'Attente

```bash
# Afficher les logs de la queue
docker-compose logs -f queue

# Redémarrer le worker de queue (prend en compte les changements de code)
docker-compose restart queue

# Arrêter le worker de queue
docker-compose stop queue

# Démarrer le worker de queue
docker-compose start queue
```

---

## Tester la Connexion à la Base de Données

### Méthode 1 : Script de Test Automatisé (Recommandé)

Un script de test complet a été créé pour vous :

```bash
# Exécuter le test complet de base de données
make test-db

# Ou manuellement :
docker-compose exec app php test-db-connection.php
```

**Ce qu'il teste :**
1. ✓ L'extension OCI8 est chargée
2. ✓ L'extension PDO_OCI est chargée
3. ✓ OCI8 peut se connecter à Oracle
4. ✓ PDO_OCI peut se connecter à Oracle
5. ✓ Laravel peut se connecter à la base de données
6. ✓ Affiche la version d'Oracle
7. ✓ Vérifie si la table migrations existe

**Sortie Attendue :**
```
=================================================
Oracle Database Connection Test
=================================================

Configuration:
  Host: oracle
  Port: 1521
  Service: FREEPDB1
  Username: laravel
  Password: ****************

1. Checking OCI8 Extension...
   ✓ OCI8 extension is loaded
   Version: 3.3.0

2. Checking PDO_OCI Extension...
   ✓ PDO_OCI extension is loaded

3. Testing OCI8 Connection...
   Connection string: //oracle:1521/FREEPDB1
   ✓ OCI8 connection successful!
   ✓ Test query successful (SELECT * FROM DUAL)
   Database: Oracle Database 23ai Free Release 23.0.0.0.0

4. Testing PDO_OCI Connection...
   DSN: oci:dbname=//oracle:1521/FREEPDB1;charset=AL32UTF8
   ✓ PDO_OCI connection successful!
   ✓ Test query successful (SELECT * FROM DUAL)
   Connected as: LARAVEL

5. Testing Laravel Database Connection...
   ✓ Laravel database connection successful!
   Driver: oracle
   Database: FREEPDB1
   ✓ Migrations table exists

=================================================
Test Complete!
=================================================
```

### Méthode 2 : Vérifier les Extensions PHP

Vérifier que les extensions Oracle sont chargées :

```bash
# Vérifier les extensions
make test-extensions

# Ou manuellement :
docker-compose exec app php -m | grep -E "oci8|pdo_oci"
```

**Sortie Attendue :**
```
oci8
pdo_oci
```

### Méthode 3 : Vérifier le Statut d'Oracle Database

Vérifier qu'Oracle est en cours d'exécution et en bonne santé :

```bash
# Vérifier la santé de la base de données
make db-status

# Ou manuellement :
docker-compose exec oracle healthcheck.sh
```

### Méthode 4 : Laravel Tinker (Interactif)

Tester la connexion à la base de données de manière interactive :

```bash
docker-compose exec app php artisan tinker
```

Ensuite, exécutez ces commandes dans Tinker :

```php
// Tester la connexion
DB::connection()->getPdo();
// Devrait retourner : objet PDO

// Requête simple
DB::select('SELECT * FROM DUAL');
// Devrait retourner : tableau avec un élément

// Obtenir l'utilisateur actuel
DB::select('SELECT USER FROM DUAL');
// Devrait retourner : [{"user": "LARAVEL"}]

// Obtenir la version de la base de données
DB::select('SELECT BANNER FROM V$VERSION WHERE ROWNUM = 1');

// Vérifier les tables
DB::select('SELECT table_name FROM user_tables');

// Tester si les migrations ont été exécutées
Schema::hasTable('migrations');
// Devrait retourner : true (après exécution des migrations)

// Quitter tinker
exit
```

### Méthode 5 : Connexion Directe SQL*Plus

Se connecter directement à Oracle en utilisant SQL*Plus :

```bash
# Se connecter en tant qu'utilisateur Laravel
make oracle-shell

# Ou manuellement :
docker-compose exec oracle sqlplus laravel/laravel_password@FREEPDB1
```

Ensuite, exécutez des commandes SQL :

```sql
-- Vérifier l'utilisateur actuel
SELECT USER FROM DUAL;

-- Lister toutes les tables
SELECT table_name FROM user_tables;

-- Quitter SQL*Plus
EXIT;
```

### Méthode 6 : Exécuter les Migrations

Le test ultime - exécuter les migrations Laravel :

```bash
# Exécuter les migrations
make migrate

# Ou manuellement :
docker-compose exec app php artisan migrate
```

**Sortie Attendue :**
```
   INFO  Preparing database.

  Creating migration table ..................................... 50ms DONE

   INFO  Running migrations.

  2014_10_12_000000_create_users_table ........................ 120ms DONE
  2014_10_12_100000_create_password_reset_tokens_table ........ 89ms DONE
  ...
```

---

## Dépannage des Problèmes de Connexion

### Problème : "OCI8 extension not loaded"

**Solution :**
```bash
# Reconstruire le conteneur app
docker-compose build app
docker-compose up -d

# Vérifier l'installation
docker-compose exec app php -m | grep oci8
```

### Problème : "ORA-12154: TNS:could not resolve the connect identifier"

**Cause :** Mauvais nom de service ou chaîne de connexion

**Solution :**
```bash
# Vérifier le fichier .env
docker-compose exec app cat .env | grep DB_

# Devrait afficher :
# DB_CONNECTION=oracle
# DB_HOST=oracle
# DB_SERVICE_NAME=FREEPDB1
```

### Problème : "ORA-01017: invalid username/password"

**Cause :** Mauvais identifiants

**Solution :**
```bash
# Réinitialiser le mot de passe utilisateur Oracle
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1

SQL> ALTER USER laravel IDENTIFIED BY laravel_password;
SQL> EXIT;

# Mettre à jour .env si nécessaire
```

### Problème : "ORA-12514: TNS:listener does not currently know of service"

**Cause :** Base de données Oracle pas complètement démarrée

**Solution :**
```bash
# Attendre la fin de l'initialisation d'Oracle
docker-compose logs -f oracle

# Rechercher : "DATABASE IS READY TO USE!"

# Vérifier le statut du listener
docker-compose exec oracle lsnrctl status
```

### Problème : La connexion fonctionne mais les migrations échouent

**Cause :** Privilèges insuffisants

**Solution :**
```bash
# Accorder tous les privilèges à l'utilisateur Laravel
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1

SQL> GRANT ALL PRIVILEGES TO laravel;
SQL> EXIT;
```

---

## Référence Rapide des Commandes

| Tâche | Commande |
|------|---------|
| Tester toutes les connexions | `make test-db` |
| Vérifier les extensions PHP | `make test-extensions` |
| Vérifier le statut Oracle | `make db-status` |
| Laravel Tinker | `docker-compose exec app php artisan tinker` |
| Shell SQL*Plus | `make oracle-shell` |
| Exécuter les migrations | `make migrate` |
| Voir les logs app | `docker-compose logs -f app` |
| Voir les logs Oracle | `docker-compose logs -f oracle` |
| Voir les logs queue | `docker-compose logs -f queue` |

---

## Liste de Vérification des Tests

Après avoir démarré vos conteneurs, parcourez cette liste de vérification :

- [ ] Les conteneurs sont en cours d'exécution : `docker-compose ps`
- [ ] Oracle est en bonne santé : `make db-status`
- [ ] Les extensions PHP sont chargées : `make test-extensions`
- [ ] La connexion à la base de données fonctionne : `make test-db`
- [ ] Les migrations réussies : `make migrate`
- [ ] L'application est accessible : http://localhost:8000
- [ ] Le worker de queue est en cours d'exécution : `docker-compose logs queue`

Tout est vert ? Vous êtes prêt à développer ! 🚀

---

## Résumé de la Configuration Initiale

Voici un résumé des étapes déjà effectuées pour configurer l'application :

### 1. Génération de la Clé d'Application Laravel
```bash
docker-compose exec app php artisan key:generate
```
- Génère une clé de chiffrement unique dans `.env`
- Nécessaire pour chiffrer les sessions, cookies et données sensibles

### 2. Installation des Dépendances PHP
```bash
docker-compose exec app composer install
```
- Installe tous les packages PHP définis dans `composer.json`
- Génère l'autoloader optimisé

### 3. Exécution des Migrations de Base de Données
```bash
docker-compose exec app php artisan migrate
```
- Crée les tables suivantes :
  - `MIGRATIONS` - Suivi des migrations
  - `USERS` - Utilisateurs de l'application
  - `SESSIONS` - Sessions utilisateur
  - `CACHE` et `CACHE_LOCKS` - Système de cache
  - `JOBS` et `JOB_BATCHES` - Files d'attente
  - `FAILED_JOBS` - Jobs échoués

### 4. Installation et Build des Assets Frontend
```bash
# Installation des dépendances Node.js
docker-compose exec app npm install

# Build des assets Vite pour production
docker-compose exec app npm run build
```
- Installe les packages JavaScript/TypeScript
- Compile les assets React/Inertia.js
- Génère le manifeste Vite dans `public/build/`

### 5. Vidage des Caches
```bash
docker-compose exec app php artisan config:clear
docker-compose exec app php artisan cache:clear
docker-compose exec app php artisan view:clear
```
- Nettoie tous les caches de configuration, application et vues

### Fichiers Importants

- **`.env`** : Configuration de l'environnement (contient maintenant `APP_KEY`)
- **`config/database.php`** : Configuration de la connexion Oracle
- **`docker-compose.yml`** : Orchestration des conteneurs Docker
- **`Dockerfile`** : Image PHP 8.4.2 avec extensions Oracle

### Points d'Accès

- **Application Web** : http://localhost:8000
- **Oracle EM Express** : http://localhost:5500/em
- **Base de données Oracle** : `localhost:1521/FREEPDB1`

### Prochaines Étapes

Maintenant que l'application est configurée, vous pouvez :

1. **Développer des fonctionnalités** - L'application est prête pour le développement
2. **Créer des migrations** - `php artisan make:migration nom_migration`
3. **Créer des modèles** - `php artisan make:model NomModele`
4. **Ajouter des routes** - Modifier `routes/web.php`
5. **Développer des composants React** - Dans `resources/js/`
6. **Exécuter les tests** - `php artisan test`

---

## Support et Documentation

Pour plus d'informations sur :
- **Laravel** : https://laravel.com/docs
- **Oracle Database** : https://docs.oracle.com/
- **Docker** : https://docs.docker.com/
- **Inertia.js** : https://inertiajs.com/
- **React** : https://react.dev/

---

**Document généré le : 2025-11-10**
