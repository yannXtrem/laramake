# docker/Dockerfile
FROM php:8.2-fpm-alpine AS builder

# Dépendances système
RUN apk add --no-cache \
    nginx \
    supervisor \
    curl \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    unzip \
    git \
    nodejs \
    npm \
    oniguruma-dev

# Extensions PHP
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
    pdo_mysql \
    mysqli \
    gd \
    zip \
    opcache \
    bcmath \
    mbstring \
    exif

# Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Utilisateur dédié
RUN addgroup -g 1000 -S laravel && \
    adduser -u 1000 -S laravel -G laravel

WORKDIR /var/www/html

# Copie des fichiers de dépendances (cache Docker)
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-progress

COPY package.json package-lock.json ./
RUN npm ci && npm run production || true

# Copie du code source
COPY --chown=laravel:laravel . .

# Cache Laravel
RUN php artisan config:cache && \
    php artisan route:cache && \
    php artisan view:cache

# Permissions
RUN chmod -R 775 storage bootstrap/cache && \
    chown -R laravel:laravel storage bootstrap/cache

# Configuration PHP
RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

# Stage final
FROM alpine:3.19

# Installation Nginx, PHP-FPM, Supervisor
RUN apk add --no-cache \
    nginx \
    php82 \
    php82-fpm \
    php82-mysqli \
    php82-pdo_mysql \
    php82-mbstring \
    php82-zip \
    php82-gd \
    php82-opcache \
    php82-bcmath \
    php82-exif \
    supervisor \
    curl

# Création utilisateur
RUN addgroup -g 1000 -S laravel && \
    adduser -u 1000 -S laravel -G laravel

WORKDIR /var/www/html

# Copie des binaires PHP depuis builder
COPY --from=builder /usr/local/bin/php /usr/local/bin/php
COPY --from=builder /usr/local/lib/php/extensions /usr/local/lib/php/extensions
COPY --from=builder /usr/local/etc/php /usr/local/etc/php

# Copie de l'application
COPY --from=builder --chown=laravel:laravel /var/www/html /var/www/html

# Configuration Nginx
COPY docker/nginx.conf /etc/nginx/http.d/default.conf

# Configuration PHP-FPM
RUN sed -i 's/^listen = .*/listen = 127.0.0.1:9000/' /etc/php82/php-fpm.d/www.conf && \
    sed -i 's/^listen.allowed_clients = .*/listen.allowed_clients = 127.0.0.1/' /etc/php82/php-fpm.d/www.conf

# Configuration Supervisor
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

EXPOSE 80

CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/conf.d/supervisord.conf"]