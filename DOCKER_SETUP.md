# Docker Setup Guide

This guide will help you set up and run the Laravel application with PHP 8.4.2 and Oracle Database using Docker.

## Prerequisites

- Docker Desktop installed (Windows/Mac) or Docker Engine (Linux)
- Docker Compose v2 or later
- At least 8GB of RAM allocated to Docker
- At least 20GB of free disk space

## Quick Start

1. **Clone the repository and navigate to the project directory**

2. **Copy the environment file**
   ```bash
   cp .env.example .env
   ```

3. **Build and start the containers**
   ```bash
   docker-compose up -d --build
   ```

   This will:
   - Build the PHP 8.4.2 application container with Oracle OCI8 extension
   - Pull and start the Oracle Database Free container
   - Start Nginx web server
   - Start the queue worker

4. **Wait for Oracle Database to initialize** (first time only, takes 5-10 minutes)
   ```bash
   docker-compose logs -f oracle
   ```
   Wait until you see "DATABASE IS READY TO USE!"

5. **Generate application key**
   ```bash
   docker-compose exec app php artisan key:generate
   ```

6. **Run database migrations**
   ```bash
   docker-compose exec app php artisan migrate
   ```

7. **Access the application**
   - Application: http://localhost:8000
   - Oracle Enterprise Manager: http://localhost:5500/em

## Container Information

### Services

- **app**: PHP 8.4.2-FPM with Laravel application
- **nginx**: Nginx web server (port 8000)
- **oracle**: Oracle Database 23c Free (ports 1521, 5500)
- **queue**: Laravel queue worker (processes background jobs from database)

### Oracle Database Credentials

- **System Password**: `OraclePassword123`
- **Application User**: `laravel`
- **Application Password**: `laravel_password`
- **Database**: `FREEPDB1` (Pluggable Database)
- **Connection String**: `oracle:1521/FREEPDB1`

### Queue Worker

The **queue** service runs Laravel's queue worker to process background jobs:
- **What it does**: Processes jobs from the `jobs` table in your database
- **Use cases**: Emails, notifications, file processing, background tasks
- **Command**: `php artisan queue:work --tries=3 --timeout=90`
- **Auto-restart**: Configured with `restart: unless-stopped`

If you don't use Laravel queues, you can remove this service from `docker-compose.yml`.

## Testing Database Connection

### Quick Test
```bash
# Test database connection (comprehensive test)
make test-db

# Or manually:
docker-compose exec app php test-db-connection.php
```

### Check PHP Extensions
```bash
# Verify OCI8 and PDO_OCI are loaded
make test-extensions

# Or manually:
docker-compose exec app php -m | grep -E "oci8|pdo_oci"
```

### Check Oracle Database Status
```bash
# Check if Oracle is ready
make db-status

# Or manually:
docker-compose exec oracle healthcheck.sh
```

### Test with Laravel Tinker
```bash
docker-compose exec app php artisan tinker
```

Then in Tinker:
```php
// Test database connection
DB::connection()->getPdo();

// Run a test query
DB::select('SELECT * FROM DUAL');

// Get current database user
DB::select('SELECT USER FROM DUAL');

// Check if migrations table exists
Schema::hasTable('migrations');
```

## Common Commands

### Start containers
```bash
docker-compose up -d
```

### Stop containers
```bash
docker-compose down
```

### View logs
```bash
# All containers
docker-compose logs -f

# Specific container
docker-compose logs -f app
docker-compose logs -f oracle
docker-compose logs -f nginx
```

### Execute commands in containers
```bash
# Run artisan commands
docker-compose exec app php artisan migrate
docker-compose exec app php artisan tinker

# Access bash shell
docker-compose exec app bash

# Run composer
docker-compose exec app composer install
docker-compose exec app composer update

# Run npm
docker-compose exec app npm install
docker-compose exec app npm run build
```

### Rebuild containers
```bash
docker-compose down
docker-compose up -d --build
```

### Clear caches
```bash
docker-compose exec app php artisan cache:clear
docker-compose exec app php artisan config:clear
docker-compose exec app php artisan route:clear
docker-compose exec app php artisan view:clear
```

## Oracle Database Management

### Connect to Oracle Database
```bash
docker-compose exec oracle sqlplus laravel/laravel_password@FREEPDB1
```

### Connect as SYSTEM user
```bash
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1
```

### Check Oracle Database status
```bash
docker-compose exec oracle healthcheck.sh
```

## Troubleshooting

### Oracle Database not starting
- Ensure you have at least 8GB RAM allocated to Docker
- Check logs: `docker-compose logs oracle`
- Oracle takes 5-10 minutes to initialize on first run

### Permission issues
```bash
# Fix storage permissions
docker-compose exec app chmod -R 775 storage bootstrap/cache
docker-compose exec app chown -R www-data:www-data storage bootstrap/cache
```

### Clear and rebuild
```bash
# Remove everything and start fresh
docker-compose down -v
docker-compose up -d --build
```

### OCI8 connection issues
Verify the Oracle extension is loaded:
```bash
docker-compose exec app php -m | grep oci
```

Should show:
- oci8
- pdo_oci

## Development Workflow

### Installing dependencies
```bash
# PHP dependencies
docker-compose exec app composer install

# Node dependencies
docker-compose exec app npm install
```

### Running migrations
```bash
docker-compose exec app php artisan migrate
```

### Running seeders
```bash
docker-compose exec app php artisan db:seed
```

### Running tests
```bash
docker-compose exec app php artisan test
```

### Building frontend assets
```bash
# Development
docker-compose exec app npm run dev

# Production
docker-compose exec app npm run build
```

## Data Persistence

- Oracle database data is persisted in a Docker volume named `oracle_data`
- Application code is mounted from your local directory
- Changes to code are reflected immediately (no rebuild needed)

## Stopping and Removing

### Stop containers (keep data)
```bash
docker-compose down
```

### Stop containers and remove volumes (delete all data)
```bash
docker-compose down -v
```

## Notes

- The Oracle Database container requires significant resources (minimum 2GB RAM)
- First startup takes 5-10 minutes while Oracle initializes
- Database data persists across container restarts
- Application code is mounted as a volume for live editing
