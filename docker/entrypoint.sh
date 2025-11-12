#!/bin/bash
set -e

echo "Starting Laravel application setup..."

# Create necessary directories
mkdir -p /var/www/html/storage/framework/sessions
mkdir -p /var/www/html/storage/framework/views
mkdir -p /var/www/html/storage/framework/cache
mkdir -p /var/www/html/storage/logs
mkdir -p /var/www/html/bootstrap/cache

# Set proper permissions
chown -R www-data:www-data /var/www/html/storage
chown -R www-data:www-data /var/www/html/bootstrap/cache
chmod -R 775 /var/www/html/storage
chmod -R 775 /var/www/html/bootstrap/cache

# Install composer dependencies if vendor doesn't exist
if [ ! -d "/var/www/html/vendor" ] || [ ! -f "/var/www/html/vendor/autoload.php" ]; then
    echo "Installing composer dependencies..."
    composer install --no-interaction --optimize-autoloader
else
    echo "Composer dependencies already installed."
fi

# Install npm dependencies if node_modules doesn't exist
if [ ! -d "/var/www/html/node_modules" ]; then
    echo "Installing npm dependencies..."
    npm ci
    echo "Building frontend assets..."
    npm run build
else
    echo "NPM dependencies already installed."
fi

echo "Setup complete! Starting PHP-FPM..."

# Execute the main command (php-fpm)
exec "$@"
