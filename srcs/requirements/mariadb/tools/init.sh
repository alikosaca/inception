#!/bin/bash
set -e

# 1. Şifreleri secrets dosyalarından oku
DB_PASSWORD=$(cat /run/secrets/db_password)
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# 2. Sistem tabloları yoksa oluştur
if [ ! -d "/var/lib/mysql/mysql" ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null
fi

# 3. WordPress veritabanı yoksa, ilk kurulumu yap
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then

    mariadbd --user=mysql --skip-networking &

    i=0
    until mariadb-admin ping --silent; do
        i=$((i + 1))
        if [ "$i" -ge 30 ]; then
            echo "HATA: MariaDB 30 saniye içinde başlamadı" >&2
            exit 1
        fi
        sleep 1
    done

    mariadb -u root <<EOF
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    mariadb-admin -u root -p"${DB_ROOT_PASSWORD}" shutdown
fi

# 4. MariaDB'yi asıl haliyle başlat, PID 1'i ona devret
exec mariadbd --user=mysql