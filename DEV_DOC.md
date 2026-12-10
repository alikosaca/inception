# Developer Documentation

This document explains how to set up, build, run and maintain the
Inception stack as a developer.

## 1. Set up the environment from scratch

### Prerequisites

- A Linux virtual machine (developed on Debian 13). Your user name should
  be your 42 login, because data is stored in `/home/<login>/data`.
- **Docker Engine** and the **Docker Compose plugin**, installed from
  Docker's official repository:
  https://docs.docker.com/engine/install/debian/
- **make** and **git**:

```bash
sudo apt update
sudo apt install make git
```

- Your user in the `docker` group, to run Docker without `sudo`
  (log out and back in afterwards):

```bash
sudo usermod -aG docker $USER
```

Check the installation:

```bash
docker run --rm hello-world
docker compose version
make --version
```

### Get the code

```bash
git clone <repository-url> inception
cd inception
```

### Create the secrets

Passwords are never stored in Git. Create one file per password in
`secrets/`. Use `printf`, not `echo`: `echo` adds a newline that would
become part of the password.

```bash
mkdir -p secrets
printf "db_password_here"        > secrets/db_password.txt
printf "db_root_password_here"   > secrets/db_root_password.txt
printf "wp_admin_password_here"  > secrets/wp_admin_password.txt
printf "wp_user_password_here"   > secrets/wp_user_password.txt
```

| File                    | Used by            | Purpose                              |
|-------------------------|--------------------|--------------------------------------|
| `db_password.txt`       | mariadb, wordpress | Password of the WordPress DB user    |
| `db_root_password.txt`  | mariadb            | MariaDB root password                |
| `wp_admin_password.txt` | wordpress          | WordPress administrator password     |
| `wp_user_password.txt`  | wordpress          | WordPress author password            |

### Create the environment file

Create `srcs/.env`:

```bash
DOMAIN_NAME=akosaca.42.fr

# MariaDB
DB_HOST=mariadb
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser

# WordPress
WP_TITLE=Inception
WP_ADMIN_USER=akosaca
WP_ADMIN_EMAIL=akosaca@student.42istanbul.com.tr
WP_USER=yazar
WP_USER_EMAIL=yazar@example.com
```

| Variable          | Meaning                                                        |
|-------------------|----------------------------------------------------------------|
| `DOMAIN_NAME`     | Address of the website                                         |
| `DB_HOST`         | Name of the MariaDB service on the Docker network              |
| `MYSQL_DATABASE`  | Name of the WordPress database                                 |
| `MYSQL_USER`      | Database user used by WordPress                                |
| `WP_TITLE`        | Title of the website                                           |
| `WP_ADMIN_USER`   | Administrator name. **Must not contain "admin"**               |
| `WP_ADMIN_EMAIL`  | Administrator email                                            |
| `WP_USER`         | Second user (author role)                                      |
| `WP_USER_EMAIL`   | Second user's email                                            |

Do not name a variable `MYSQL_HOST`: the `mariadb` command line client
reads it automatically and would try to connect over the network instead
of the local socket during the database initialisation.

### Point the domain to the machine

```bash
echo "127.0.0.1 akosaca.42.fr" | sudo tee -a /etc/hosts
```

## 2. Build and launch

```bash
make
```

What happens:

1. The Makefile creates `/home/akosaca/data/mariadb` and
   `/home/akosaca/data/wordpress` (Docker does not create them itself).
2. It runs `docker compose -f srcs/docker-compose.yml up -d --build`.
3. Compose builds the three images from `srcs/requirements/*/Dockerfile`.
   `pull_policy: build` makes sure no image is pulled from Docker Hub.
4. Compose creates the `inception` network and the two named volumes,
   then starts `mariadb`, `wordpress` and `nginx` in that order.
5. On the first start, MariaDB creates the database and users. Compose
   waits until MariaDB's healthcheck reports it as healthy, then starts
   WordPress, which installs itself with WP-CLI.

The first build and installation take a few minutes. Follow them with:

```bash
make logs
```

### Makefile targets

| Target        | Containers | Images  | Data      |
|---------------|------------|---------|-----------|
| `make`        | created    | built   | kept      |
| `make down`   | removed    | kept    | kept      |
| `make clean`  | removed    | removed | kept      |
| `make fclean` | removed    | removed | **deleted** |
| `make re`     | `fclean` then `make`              |||

### Project structure

```
.
├── Makefile
├── secrets/                     # passwords (ignored by Git)
└── srcs/
    ├── .env                     # environment variables (ignored by Git)
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/50-server.cnf      # listen on all interfaces
        │   └── tools/init.sh           # first-run DB setup, then exec mariadbd
        ├── wordpress/
        │   ├── Dockerfile
        │   ├── conf/www.conf           # php-fpm listens on port 9000
        │   └── tools/setup.sh          # first-run WP install, then exec php-fpm
        └── nginx/
            ├── Dockerfile              # also generates the TLS certificate
            └── conf/inception.conf     # HTTPS server, FastCGI to wordpress:9000
```

## 3. Manage containers and volumes

For readability, define this alias first:

```bash
alias dc="docker compose -f srcs/docker-compose.yml"
```

### Containers

| Task                                   | Command                                |
|----------------------------------------|----------------------------------------|
| Status of the services                 | `dc ps`                                |
| Logs of all services (live)            | `dc logs -f`                           |
| Logs of one service                    | `docker logs wordpress`                |
| Open a shell in a container            | `docker exec -it wordpress bash`       |
| Run one command in a container         | `docker exec wordpress wp user list --allow-root` |
| Restart one service                    | `dc restart nginx`                     |
| Rebuild and restart one service        | `dc up -d --build nginx`               |
| Check which process is PID 1           | `docker exec nginx cat /proc/1/cmdline \| tr '\0' ' '` |
| Number of automatic restarts           | `docker inspect -f '{{.RestartCount}}' nginx` |

After editing a `Dockerfile`, a file in `conf/` or a script in `tools/`,
the image must be rebuilt: `dc up -d --build <service>`.
Editing `srcs/.env` only requires recreating the container: `dc up -d`.

### Volumes and network

| Task                                  | Command                               |
|---------------------------------------|---------------------------------------|
| List volumes                          | `docker volume ls`                    |
| Show where a volume stores its data   | `docker volume inspect mariadb_data`  |
| Show the network and container IPs    | `docker network inspect inception`    |

### Database

Connect to MariaDB as the WordPress user:

```bash
docker exec -it mariadb mariadb -u wpuser -p wordpress
```

## 4. Where the data is stored and how it persists

| Data                                     | Named volume     | Host folder                    |
|------------------------------------------|------------------|--------------------------------|
| Database (posts, users, settings)        | `mariadb_data`   | `/home/akosaca/data/mariadb`   |
| WordPress files (PHP code, uploads, themes) | `wordpress_data` | `/home/akosaca/data/wordpress` |

Both are **Docker named volumes** using the `local` driver with
`driver_opts` (`type: none`, `o: bind`, `device: <folder>`), so Docker
manages them by name while their data lives in `/home/akosaca/data`.

`wordpress_data` is mounted at `/var/www/html` in both `wordpress` and
`nginx`: WordPress writes the files, NGINX reads static files (CSS,
images) directly and forwards `.php` requests to php-fpm. The path must be
the same in both containers, because NGINX sends the script path to
php-fpm.

### How persistence works

- Containers can be removed at any time (`make down`): the data stays in
  `/home/akosaca/data`.
- On start, `init.sh` checks for the marker file
  `/var/lib/mysql/.inception_initialized`, which it writes only after a
  successful setup, and `setup.sh` checks whether
  `/var/www/html/wp-config.php` exists. If so, the installation is skipped
  and the existing data is used.
- Secrets are therefore only used during the **first** installation.
  Changing a secret later does not change an existing password
  (see `USER_DOC.md`).

### Reset everything

```bash
make fclean
```

`docker compose down -v` removes the volumes from Docker, but not the
files in their host folder, so the Makefile also deletes
`/home/akosaca/data` with `sudo` (the files belong to the `mysql` and
`www-data` users of the containers).

## 5. Troubleshooting

| Symptom                                                   | Likely cause                                                  |
|-----------------------------------------------------------|---------------------------------------------------------------|
| A container is not in `dc ps`                             | Its startup script failed: read `docker logs <service>`       |
| `Bind on unix socket: No such file or directory` (mariadb)| `/run/mysqld` missing or misspelled in the Dockerfile         |
| `dependency failed to start: container mariadb is unhealthy` | MariaDB's setup failed: read `docker logs mariadb`         |
| WordPress cannot reach the database                       | `DB_HOST` in `srcs/.env` does not match the MariaDB service name |
| `Access denied for user 'wpuser'`                         | Password changed after the first install: `make re`           |
| `Extracting a zip file requires ZipArchive`               | `php-zip` missing in the WordPress image                      |
| `docker stop` takes 10 seconds                            | The main program is not PID 1 (missing `exec`)                |
| `Conflict. The container name ... is already in use`      | An old container exists: `docker rm -f <name>`                |
| `missing separator` from make                             | Makefile commands must start with a Tab, not spaces           |
| Browser: "Your connection is not private"                 | Expected: the certificate is self-signed                      |