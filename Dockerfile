FROM php:8.4.2-fpm

# Set working directory
WORKDIR /var/www/html

# Install system dependencies
RUN apt-get update && apt-get install -y \
    git \
    curl \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    zip \
    unzip \
    wget \
    libaio1 \
    libaio-dev \
    supervisor \
    build-essential \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install Oracle Instant Client
RUN mkdir /opt/oracle \
    && cd /opt/oracle \
    && wget -q https://download.oracle.com/otn_software/linux/instantclient/2350000/instantclient-basic-linux.x64-23.5.0.24.07.zip \
    && wget -q https://download.oracle.com/otn_software/linux/instantclient/2350000/instantclient-sdk-linux.x64-23.5.0.24.07.zip \
    && unzip -q -o instantclient-basic-linux.x64-23.5.0.24.07.zip \
    && unzip -q -o instantclient-sdk-linux.x64-23.5.0.24.07.zip \
    && rm -f instantclient-basic-linux.x64-23.5.0.24.07.zip instantclient-sdk-linux.x64-23.5.0.24.07.zip \
    && cd /opt/oracle/instantclient* \
    && echo /opt/oracle/instantclient* > /etc/ld.so.conf.d/oracle-instantclient.conf \
    && ldconfig

# Set Oracle environment variables
ENV LD_LIBRARY_PATH=/opt/oracle/instantclient_23_5:$LD_LIBRARY_PATH
ENV ORACLE_HOME=/opt/oracle/instantclient_23_5

# Install PHP extensions
RUN docker-php-ext-install pdo_mysql mbstring exif pcntl bcmath gd

# Install OCI8 and PDO_OCI extensions via PECL
RUN echo "instantclient,/opt/oracle/instantclient_23_5" | pecl install oci8-3.3.0 \
    && docker-php-ext-enable oci8 \
    && echo "instantclient,/opt/oracle/instantclient_23_5" | pecl install pdo_oci \
    && docker-php-ext-enable pdo_oci

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Copy custom PHP configuration
COPY docker/php/php.ini /usr/local/etc/php/conf.d/custom.ini

# Install Node.js 20.x and npm
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get update \
    && apt-get install -y nodejs \
    && node --version \
    && npm --version \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Copy entrypoint script
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Expose port 9000 for PHP-FPM
EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm"]
