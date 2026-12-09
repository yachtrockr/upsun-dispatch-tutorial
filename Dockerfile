FROM php:8.3-apache

RUN apt-get update \
    && apt-get install -y --no-install-recommends git unzip \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Symfony's post-install scripts need the application files.
COPY . .

# Keep Symfony's Composer plugins enabled during the Docker build.
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --no-interaction --optimize-autoloader \
    && chown -R www-data:www-data /var/www/html

# Serve public/ on port 8080 and route clean URLs through Symfony.
RUN sed -i 's/^Listen 80$/Listen 8080/' /etc/apache2/ports.conf \
    && printf '%s\n' \
        '<VirtualHost *:8080>' \
        '    DocumentRoot /var/www/html/public' \
        '    <Directory /var/www/html/public>' \
        '        Require all granted' \
        '        DirectoryIndex index.php' \
        '        FallbackResource /index.php' \
        '    </Directory>' \
        '</VirtualHost>' \
        > /etc/apache2/sites-available/000-default.conf

EXPOSE 8080
