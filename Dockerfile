FROM php:8.3-apache

# Install system tools needed by Composer (git, unzip)
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Copy Composer binary from the official Composer image
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Point Apache's web root to your /public folder
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

# Configure Apache to listen on Fly.io's default port 8080 and enable mod_rewrite
RUN sed -i 's/80/8080/g' /etc/apache2/sites-available/000-default.conf /etc/apache2/ports.conf \
    && a2enmod rewrite
    # Set working directory
WORKDIR /var/www/html

# Copy dependency files first to leverage Docker layer caching
COPY composer.json composer.lock* ./

# Install production PHP dependencies
RUN composer install --no-dev --no-interaction --optimize-autoloader

# Copy the rest of your repository files
COPY . .

# Ensure Apache owns the files (helpful if your app writes cache/logs)
RUN chown -R www-data:www-data /var/www/html

EXPOSE 8080
