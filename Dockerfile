FROM php:8.2.35-apache
RUN apt-get update \
    && apt-get install -y --no-install-recommends libsqlite3-dev \
    && docker-php-ext-install pdo pdo_sqlite \
    && rm -rf /var/lib/apt/lists/* \
    && sed -i 's|access.log combined$|access.log combined_noquerystring|' /etc/apache2/sites-available/000-default.conf
COPY php.ini /usr/local/etc/php/conf.d/app.ini
COPY apache.conf /etc/apache2/conf-enabled/noquerystring.conf
COPY config/ /var/www/html/
COPY docker-entrypoint.sh /usr/local/bin/aaisp-entrypoint
RUN chmod +x /usr/local/bin/aaisp-entrypoint

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD ["php", "-r", "$body = @file_get_contents('http://127.0.0.1/health.php'); $health = json_decode($body ?: '', true); exit(($health['status'] ?? '') === 'ok' ? 0 : 1);"]

ENTRYPOINT ["aaisp-entrypoint"]
CMD ["apache2-foreground"]
