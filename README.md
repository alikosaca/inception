*This project has been created as part of the 42 curriculum by akosaca.*

# Inception

## Description

Inception is a system administration project that sets up a small web
infrastructure using Docker Compose inside a virtual machine.

The stack serves a WordPress website over HTTPS and is made of three
services, each running in its own container:

- **NGINX**: the only entry point, listening on port 443 with TLSv1.2/TLSv1.3 only.
- **WordPress + php-fpm**: runs the WordPress PHP code. No web server inside.
- **MariaDB**: stores the WordPress database.

Every image is built from my own Dockerfile on top of `debian:bookworm`
(the penultimate stable Debian release). No ready-made images are pulled
from Docker Hub, apart from the Debian base image.

## Instructions

### Requirements

- A Linux virtual machine with Docker Engine, the Docker Compose plugin and `make`.
- `sudo` rights (used by `make fclean` to delete the data folder).

### 1. Create the secrets

Passwords are not stored in the repository. Create them in the `secrets/` folder:

    mkdir -p secrets
    printf "your_db_password"         > secrets/db_password.txt
    printf "your_db_root_password"    > secrets/db_root_password.txt
    printf "your_wp_admin_password"   > secrets/wp_admin_password.txt
    printf "your_wp_user_password"    > secrets/wp_user_password.txt

### 2. Create the environment file

Create `srcs/.env` (see `DEV_DOC.md` for the full list of variables).

### 3. Point the domain to the machine

    echo "127.0.0.1 akosaca.42.fr" | sudo tee -a /etc/hosts

### 4. Build and run

| Command       | Effect                                                        |
|---------------|---------------------------------------------------------------|
| `make`        | Create data folders, build the images and start the stack     |
| `make down`   | Stop and remove the containers (data is kept)                 |
| `make clean`  | `down` + remove the images (data is kept)                     |
| `make fclean` | Remove everything, including volumes and `/home/akosaca/data` |
| `make re`     | `fclean` then `make`                                          |
| `make ps`     | Show the containers' status                                   |
| `make logs`   | Show the containers' logs                                     |

Then open `https://akosaca.42.fr` in a browser. The certificate is
self-signed, so the browser will show a warning: this is expected.

## Project description

### How Docker is used

Each service has its own folder in `srcs/requirements/` with a `Dockerfile`,
a `conf/` folder (configuration files copied into the image) and a `tools/`
folder (startup scripts).

- **MariaDB**: `tools/init.sh` creates the database, the WordPress user and
  the root password on the first start only, then replaces itself with
  `mariadbd` using `exec`.
- **WordPress**: `tools/setup.sh` installs WordPress with WP-CLI on the
  first start only (two users: an administrator and an author), then replaces
  itself with `php-fpm8.2 -F` using `exec`. Compose only starts it once
  MariaDB's healthcheck reports it as healthy.
- **NGINX**: a self-signed certificate is generated with `openssl` at build
  time. PHP requests are forwarded to `wordpress:9000` with FastCGI.

### Main design choices

- **Each main program runs as PID 1 in the foreground** (`exec`, `daemon off;`,
  `php-fpm -F`). No `tail -f`, `sleep infinity` or infinite loops. This way
  `docker stop` signals reach the real program, and the `restart` policy works
  when the program crashes.
- **First-run detection**: MariaDB writes a marker file
  (`.inception_initialized`) at the end of a successful setup, and WordPress
  checks for `wp-config.php`, so restarting a container never reinstalls
  anything. If MariaDB's setup fails, no marker is written and the next start
  tries again.
- **No wait loops in the scripts**: MariaDB has a Docker healthcheck
  (`mariadb-admin ping`), and WordPress uses `depends_on` with
  `condition: service_healthy`, so Docker starts WordPress only when the
  database accepts connections.
- **Logs go to stdout/stderr** so they are visible with `docker logs`.
- **Each container only receives the secrets it needs.**

### Virtual Machines vs Docker

A **virtual machine** emulates a whole computer: it runs its own operating
system kernel, has its own allocated RAM and virtual disk, and takes minutes
to boot. Isolation is very strong.

A **Docker container** is an isolated process that **shares the host's kernel**.
Isolation is provided by Linux namespaces (what the process can see) and
cgroups (how many resources it can use). Containers start in less than a
second and weigh megabytes instead of gigabytes, but isolation is weaker
than in a VM.

In this project both are used: the VM is the host, and the three services
run as containers inside it.

### Secrets vs Environment Variables

**Environment variables** are passed to a container at start. They are easy
to use, but easy to read: `docker inspect` shows them, and they can leak into
logs or error messages.

**Docker secrets** are mounted as read-only files in `/run/secrets/`.
Their values do not appear in `docker inspect`, and each container only
gets the secrets it is given.

In this project, non-sensitive settings (domain name, database name, user
names) are in `srcs/.env`, and **every password is a secret**. Both `.env`
and `secrets/` are ignored by Git.

### Docker Network vs Host Network

With a **user-defined Docker network** (bridge), containers get their own
private network. They can reach each other **by name** thanks to Docker's
internal DNS (for example `mariadb` or `wordpress:9000`), and they are
isolated from the outside. Only the ports explicitly published with `ports:`
are reachable from the host.

With **host network**, a container uses the host's network directly: every
port it opens is opened on the host, and there is no isolation between
containers. It is forbidden in this project.

Here, the three containers share the `inception` network, and only NGINX
publishes a port (443).

### Docker Volumes vs Bind Mounts

A **bind mount** connects a host folder directly into a container. Docker
does not manage it: it does not appear in `docker volume ls`.

A **named volume** is managed by Docker: it has a name, can be listed,
inspected and removed with Docker commands, and is independent from any
container's life.

This project uses **named volumes** (`mariadb_data` and `wordpress_data`), as
required. Their `local` driver is configured with `driver_opts` so that their
data is stored in `/home/akosaca/data` on the host. They are still Docker
named volumes, not bind mounts: they appear in `docker volume ls`.

## Resources

- [Docker Docs](https://docs.docker.com/)
- [OverlayFs](https://embeddedcomputing.com/technology/processing/understand-what-an-overlayfs-is-and-how-it-works)
- [Container](https://www.scoutapm.com/blog/what-is-a-docker-container)
- [Image](https://docs.docker.com/engine/network/)
- [NGINX](https://nginx.org/en/docs/http/configuring_https_servers.html)

### How AI was used

I created a roadmap outlining what the project requires and which concepts I needed to learn. Then, for each concept, I started by asking AI what it was, requested examples, and asked for information on how to use it.

I typed every configuration file and script myself and tested every part
of the project.