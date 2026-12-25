#!/bin/sh
set -e

DB_PASS=$(tr -d '\r\n' < /run/secrets/db_password)
WP_ADMIN_PASS=$(tr -d '\r\n' < /run/secrets/wp_admin_password)
WP_USER_PASS=$(tr -d '\r\n' < /run/secrets/wp_user_password)

FPM_BIN=$(command -v php-fpm8.2 || command -v php-fpm)
FPM_CONF_DIR=$(dirname "$(find /etc/php -name 'www.conf' | head -n 1)")

mkdir -p /run/php /var/www/html
cp /tmp/www.conf "${FPM_CONF_DIR}/www.conf"

export DB_PASS_ENV="${DB_PASS}"

until php -r '
$pdo = new PDO(
"mysql:host=mariadb;port=3306;dbname=" . getenv("MYSQL_DATABASE"),
getenv("MYSQL_USER"),
getenv("DB_PASS_ENV"),
[PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
);
' >/dev/null 2>&1; do
sleep 2
done

cd /var/www/html

if [ ! -f wp-config.php ]; then
wp core download --allow-root
wp config create \
    --allow-root \
    --dbname="${MYSQL_DATABASE}" \
    --dbuser="${MYSQL_USER}" \
    --dbpass="${DB_PASS}" \
    --dbhost="mariadb:3306"
fi

if ! wp core is-installed --allow-root >/dev/null 2>&1; then
wp core install \
    --allow-root \
    --url="https://${DOMAIN_NAME}" \
    --title="${WP_TITLE}" \
    --admin_user="${WP_ADMIN_USER}" \
    --admin_password="${WP_ADMIN_PASS}" \
    --admin_email="${WP_ADMIN_EMAIL}" \
    --skip-email
fi

if ! wp user get "${WP_USER}" --allow-root >/dev/null 2>&1; then
wp user create \
    "${WP_USER}" \
    "${WP_USER_EMAIL}" \
    --allow-root \
    --role="${WP_USER_ROLE}" \
    --user_pass="${WP_USER_PASS}"
fi

chown -R www-data:www-data /var/www/html /run/php

exec "${FPM_BIN}" -F
