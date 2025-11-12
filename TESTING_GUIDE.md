# Database Connection Testing Guide

## Understanding the Queue Service

### What is the Queue Service?

The **queue** service in your Docker setup is a dedicated container that runs Laravel's queue worker. It's like having a separate worker that handles background tasks while your main application serves web requests.

```yaml
queue:
  command: php artisan queue:work --tries=3 --timeout=90
```

### How It Works

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│   User      │────▶│  App (Nginx) │────▶│   Oracle    │
│  Browser    │     │  + PHP-FPM   │     │  Database   │
└─────────────┘     └──────────────┘     └─────────────┘
                            │                     ▲
                            │ Adds Jobs           │
                            ▼                     │
                    ┌──────────────┐              │
                    │    Queue     │──────────────┘
                    │   Worker     │  Processes Jobs
                    └──────────────┘
```

### When Do You Need It?

**You NEED the queue service if your app:**
- Sends emails (password resets, notifications)
- Processes uploaded files
- Generates reports or PDFs
- Makes API calls to external services
- Performs heavy calculations
- Sends notifications

**You DON'T need it if:**
- Your app is simple CRUD (Create, Read, Update, Delete)
- All operations are synchronous
- You don't dispatch any Laravel jobs

### How to Check if You're Using Queues

```bash
# Search for queue usage in your code
docker-compose exec app grep -r "dispatch\|Mail::queue\|->queue()" app/

# Check if jobs table exists
docker-compose exec app php artisan tinker
>>> Schema::hasTable('jobs');
```

### Queue Service Commands

| Command | Description |
|---------|-------------|
| `--tries=3` | Retry failed jobs 3 times before giving up |
| `--timeout=90` | Kill jobs running longer than 90 seconds |
| `queue:work` | Process jobs continuously (stays running) |

### Managing the Queue

```bash
# View queue logs
docker-compose logs -f queue

# Restart queue worker (picks up code changes)
docker-compose restart queue

# Stop queue worker
docker-compose stop queue

# Start queue worker
docker-compose start queue
```

---

## Testing Database Connection

### Method 1: Automated Test Script (Recommended)

I've created a comprehensive test script for you:

```bash
# Run the complete database test
make test-db

# Or manually:
docker-compose exec app php test-db-connection.php
```

**What it tests:**
1. ✓ OCI8 extension is loaded
2. ✓ PDO_OCI extension is loaded
3. ✓ OCI8 can connect to Oracle
4. ✓ PDO_OCI can connect to Oracle
5. ✓ Laravel can connect to database
6. ✓ Shows Oracle version
7. ✓ Checks if migrations table exists

**Expected Output:**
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

### Method 2: Check PHP Extensions

Verify that Oracle extensions are loaded:

```bash
# Check extensions
make test-extensions

# Or manually:
docker-compose exec app php -m | grep -E "oci8|pdo_oci"
```

**Expected Output:**
```
oci8
pdo_oci
```

### Method 3: Check Oracle Database Status

Verify Oracle is running and healthy:

```bash
# Check database health
make db-status

# Or manually:
docker-compose exec oracle healthcheck.sh
```

### Method 4: Laravel Tinker (Interactive)

Test database connection interactively:

```bash
docker-compose exec app php artisan tinker
```

Then run these commands in Tinker:

```php
// Test connection
DB::connection()->getPdo();
// Should return: PDO object

// Simple query
DB::select('SELECT * FROM DUAL');
// Should return: array with one element

// Get current user
DB::select('SELECT USER FROM DUAL');
// Should return: [{"user": "LARAVEL"}]

// Get database version
DB::select('SELECT BANNER FROM V$VERSION WHERE ROWNUM = 1');

// Check tables
DB::select('SELECT table_name FROM user_tables');

// Test if migrations ran
Schema::hasTable('migrations');
// Should return: true (after running migrations)

// Exit tinker
exit
```

### Method 5: Direct SQL*Plus Connection

Connect directly to Oracle using SQL*Plus:

```bash
# Connect as Laravel user
make oracle-shell

# Or manually:
docker-compose exec oracle sqlplus laravel/laravel_password@FREEPDB1
```

Then run SQL commands:

```sql
-- Check current user
SELECT USER FROM DUAL;

-- List all tables
SELECT table_name FROM user_tables;

-- Exit SQL*Plus
EXIT;
```

### Method 6: Run Migrations

The ultimate test - run Laravel migrations:

```bash
# Run migrations
make migrate

# Or manually:
docker-compose exec app php artisan migrate
```

**Expected Output:**
```
   INFO  Preparing database.

  Creating migration table ..................................... 50ms DONE

   INFO  Running migrations.

  2014_10_12_000000_create_users_table ........................ 120ms DONE
  2014_10_12_100000_create_password_reset_tokens_table ........ 89ms DONE
  ...
```

---

## Troubleshooting Connection Issues

### Issue: "OCI8 extension not loaded"

**Solution:**
```bash
# Rebuild the app container
docker-compose build app
docker-compose up -d

# Verify installation
docker-compose exec app php -m | grep oci8
```

### Issue: "ORA-12154: TNS:could not resolve the connect identifier"

**Cause:** Wrong service name or connection string

**Solution:**
```bash
# Check .env file
docker-compose exec app cat .env | grep DB_

# Should show:
# DB_CONNECTION=oracle
# DB_HOST=oracle
# DB_SERVICE_NAME=FREEPDB1
```

### Issue: "ORA-01017: invalid username/password"

**Cause:** Wrong credentials

**Solution:**
```bash
# Reset Oracle user password
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1

SQL> ALTER USER laravel IDENTIFIED BY laravel_password;
SQL> EXIT;

# Update .env if needed
```

### Issue: "ORA-12514: TNS:listener does not currently know of service"

**Cause:** Oracle database not fully started

**Solution:**
```bash
# Wait for Oracle to finish initialization
docker-compose logs -f oracle

# Look for: "DATABASE IS READY TO USE!"

# Check listener status
docker-compose exec oracle lsnrctl status
```

### Issue: Connection works but migrations fail

**Cause:** Insufficient privileges

**Solution:**
```bash
# Grant all privileges to Laravel user
docker-compose exec oracle sqlplus system/OraclePassword123@FREEPDB1

SQL> GRANT ALL PRIVILEGES TO laravel;
SQL> EXIT;
```

---

## Quick Reference Commands

| Task | Command |
|------|---------|
| Test all connections | `make test-db` |
| Check PHP extensions | `make test-extensions` |
| Check Oracle status | `make db-status` |
| Laravel Tinker | `docker-compose exec app php artisan tinker` |
| SQL*Plus shell | `make oracle-shell` |
| Run migrations | `make migrate` |
| View app logs | `docker-compose logs -f app` |
| View Oracle logs | `docker-compose logs -f oracle` |
| View queue logs | `docker-compose logs -f queue` |

---

## Testing Checklist

After starting your containers, run through this checklist:

- [ ] Containers are running: `docker-compose ps`
- [ ] Oracle is healthy: `make db-status`
- [ ] PHP extensions loaded: `make test-extensions`
- [ ] Database connection works: `make test-db`
- [ ] Migrations successful: `make migrate`
- [ ] Application accessible: http://localhost:8000
- [ ] Queue worker running: `docker-compose logs queue`

All green? You're ready to develop! 🚀
