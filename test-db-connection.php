#!/usr/bin/env php
<?php
/**
 * Oracle Database Connection Test Script
 *
 * This script tests the connection to Oracle Database using both OCI8 and PDO_OCI
 * Run this inside the Docker container: docker-compose exec app php test-db-connection.php
 */

echo "=================================================\n";
echo "Oracle Database Connection Test\n";
echo "=================================================\n\n";

// Load environment variables
if (file_exists(__DIR__ . '/.env')) {
    $lines = file(__DIR__ . '/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    foreach ($lines as $line) {
        if (strpos(trim($line), '#') === 0) {
            continue;
        }
        if (strpos($line, '=') !== false) {
            list($key, $value) = explode('=', $line, 2);
            $key = trim($key);
            $value = trim($value, " \t\n\r\0\x0B\"'");
            putenv("$key=$value");
            $_ENV[$key] = $value;
        }
    }
}

// Get database credentials from environment
$host = getenv('DB_HOST') ?: 'oracle';
$port = getenv('DB_PORT') ?: '1521';
$serviceName = getenv('DB_SERVICE_NAME') ?: 'FREEPDB1';
$username = getenv('DB_USERNAME') ?: 'laravel';
$password = getenv('DB_PASSWORD') ?: 'laravel_password';

echo "Configuration:\n";
echo "  Host: $host\n";
echo "  Port: $port\n";
echo "  Service: $serviceName\n";
echo "  Username: $username\n";
echo "  Password: " . str_repeat('*', strlen($password)) . "\n\n";

// Test 1: Check if OCI8 extension is loaded
echo "1. Checking OCI8 Extension...\n";
if (extension_loaded('oci8')) {
    echo "   ✓ OCI8 extension is loaded\n";
    echo "   Version: " . phpversion('oci8') . "\n\n";
} else {
    echo "   ✗ OCI8 extension is NOT loaded\n";
    echo "   Please check your PHP configuration\n\n";
}

// Test 2: Check if PDO_OCI extension is loaded
echo "2. Checking PDO_OCI Extension...\n";
if (extension_loaded('pdo_oci')) {
    echo "   ✓ PDO_OCI extension is loaded\n\n";
} else {
    echo "   ✗ PDO_OCI extension is NOT loaded\n";
    echo "   Please check your PHP configuration\n\n";
}

// Test 3: Test OCI8 connection
echo "3. Testing OCI8 Connection...\n";
try {
    $connectionString = "//{$host}:{$port}/{$serviceName}";
    echo "   Connection string: $connectionString\n";

    $conn = @oci_connect($username, $password, $connectionString, 'AL32UTF8');

    if (!$conn) {
        $e = oci_error();
        echo "   ✗ OCI8 connection failed\n";
        echo "   Error: " . htmlentities($e['message'], ENT_QUOTES) . "\n\n";
    } else {
        echo "   ✓ OCI8 connection successful!\n";

        // Test query
        $stid = oci_parse($conn, 'SELECT * FROM DUAL');
        if (oci_execute($stid)) {
            echo "   ✓ Test query successful (SELECT * FROM DUAL)\n";
        }

        // Get Oracle version
        $stid = oci_parse($conn, 'SELECT BANNER FROM V$VERSION WHERE ROWNUM = 1');
        if (oci_execute($stid)) {
            $row = oci_fetch_array($stid, OCI_ASSOC);
            if ($row) {
                echo "   Database: " . $row['BANNER'] . "\n";
            }
        }

        oci_close($conn);
        echo "\n";
    }
} catch (Exception $e) {
    echo "   ✗ Exception: " . $e->getMessage() . "\n\n";
}

// Test 4: Test PDO_OCI connection
echo "4. Testing PDO_OCI Connection...\n";
try {
    if (extension_loaded('pdo_oci')) {
        $dsn = "oci:dbname=//{$host}:{$port}/{$serviceName};charset=AL32UTF8";
        echo "   DSN: $dsn\n";

        $pdo = new PDO($dsn, $username, $password);
        $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

        echo "   ✓ PDO_OCI connection successful!\n";

        // Test query
        $stmt = $pdo->query('SELECT * FROM DUAL');
        if ($stmt) {
            echo "   ✓ Test query successful (SELECT * FROM DUAL)\n";
        }

        // Get current user
        $stmt = $pdo->query('SELECT USER FROM DUAL');
        $user = $stmt->fetchColumn();
        echo "   Connected as: $user\n";

        $pdo = null;
        echo "\n";
    } else {
        echo "   ⚠ PDO_OCI extension not available\n\n";
    }
} catch (PDOException $e) {
    echo "   ✗ PDO connection failed\n";
    echo "   Error: " . $e->getMessage() . "\n\n";
}

// Test 5: Laravel database connection (if Laravel is available)
echo "5. Testing Laravel Database Connection...\n";
if (file_exists(__DIR__ . '/vendor/autoload.php') && file_exists(__DIR__ . '/bootstrap/app.php')) {
    try {
        require __DIR__ . '/vendor/autoload.php';
        $app = require_once __DIR__ . '/bootstrap/app.php';
        $app->make('Illuminate\Contracts\Console\Kernel')->bootstrap();

        $db = $app->make('db');

        // Test connection
        $result = $db->select('SELECT * FROM DUAL');
        echo "   ✓ Laravel database connection successful!\n";

        // Get connection info
        $config = $db->getConfig();
        echo "   Driver: " . ($config['driver'] ?? 'N/A') . "\n";
        echo "   Database: " . ($config['database'] ?? 'N/A') . "\n";

        // Test migrations table
        try {
            $tables = $db->select("SELECT table_name FROM user_tables WHERE table_name = 'MIGRATIONS'");
            if (count($tables) > 0) {
                echo "   ✓ Migrations table exists\n";
            } else {
                echo "   ⚠ Migrations table not found (run: php artisan migrate)\n";
            }
        } catch (Exception $e) {
            echo "   ⚠ Could not check migrations table\n";
        }

        echo "\n";
    } catch (Exception $e) {
        echo "   ✗ Laravel connection failed\n";
        echo "   Error: " . $e->getMessage() . "\n\n";
    }
} else {
    echo "   ⚠ Laravel not found (run: composer install)\n\n";
}

echo "=================================================\n";
echo "Test Complete!\n";
echo "=================================================\n";
