#!/bin/bash
set -e

DATADIR=/var/lib/mysql
MARKER="${DATADIR}/.inception_initialized"

DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)


if [ ! -f "${MARKER}" ]; then

    if [ ! -d "${DATADIR}/mysql" ]; then
        mariadb-install-db --user=mysql --datadir="${DATADIR}" > /dev/null
    fi

    mariadbd --user=mysql --bootstrap <<EOF
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
EOF

    touch "${MARKER}"
fi

exec mariadbd --user=mysql