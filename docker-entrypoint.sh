#!/bin/sh
set -eu

if [ "${1:-}" = 'apache2-foreground' ]; then
    mkdir -p /var/www/data
    if [ "$(id -u)" = '0' ]; then
        # Only persistent data needs to be writable by Apache.
        # Leave any mounted application code and its host ownership alone.
        chown -R --no-dereference www-data:www-data /var/www/data
        chmod -R u+rwX,g+rX,o-rwx /var/www/data
    fi
fi

exec docker-php-entrypoint "$@"
