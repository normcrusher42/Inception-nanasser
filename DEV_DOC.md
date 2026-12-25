# Developer Documentation (`DEV_DOC.md`)

This document describes how to set up, build, manage, inspect, and troubleshoot the **Inception** infrastructure from a developer perspective.

---

## 1. Prerequisites

Before running the project in a new environment, ensure the following are installed and configured:

- **Operating System:** Linux virtual machine
- **Required Tools:**
  - `git`
  - `make`
  - `docker` (with Docker Engine running)
  - `docker compose` (Compose v2 plugin)
- **Host Resolution:** Map the project domain to localhost in `/etc/hosts`:
  ```text
  127.0.0.1 nanasser.42.fr
  ```

---

## 2. Setting Up the Environment from Scratch

### 1. Clone the Repository
```bash
git clone <repository_url>
cd <repository_directory>
```

### 2. Configure Non-Sensitive Variables (`srcs/.env`)
Create `srcs/.env` (excluded from Git via `.gitignore`). Do **not** place passwords or API keys in this file.

Example structure:
```env
DOMAIN_NAME=nanasser.42.fr
MYSQL_DATABASE=wordpress_db
MYSQL_USER=wp_user

WP_TITLE="Inception 42"
WP_ADMIN_USER=nanasser
WP_ADMIN_EMAIL=nanasser@nanasser.42.fr
WP_USER=wp_editor
WP_USER_EMAIL=editor@nanasser.42.fr
WP_USER_ROLE=author
```
> **Important:** `WP_ADMIN_USER` must **not** contain `admin` or `Admin` in any case variation.

### 3. Create Docker Secrets (`secrets/`)
Create a `secrets/` directory at the repository root (excluded from Git) and add the required plain-text password files mounted into `/run/secrets/` inside the containers:
- Database root password
- Database user password
- WordPress administrator password
- WordPress regular user password

Ensure filenames match the `secrets:` paths declared in `srcs/docker-compose.yml`.

### 4. Prepare Host Data Directories
The named volumes bind to persistent host paths under `/home/nanasser/data/` via `driver_opts`. Ensure the `Makefile` creates these directories automatically, or create them manually if needed:
```bash
mkdir -p /home/nanasser/data/mariadb /home/nanasser/data/wordpress
```

---

## 3. Building and Launching with `Makefile`

All project lifecycle commands are managed from the root `Makefile`, which invokes `docker compose -f srcs/docker-compose.yml`:

| Command | Action |
|---|---|
| `make` / `make all` | Creates host data directories (if missing), builds all service images, and starts the stack in detached mode |
| `make down` | Stops and removes containers and the Compose network while **preserving** volumes and data |
| `make re` | Rebuilds and restarts the services |
| `make clean` | Stops containers and removes built images/networks |
| `make fclean` | Full reset: removes containers, images, networks, Docker volumes, and persistent data under `/home/nanasser/data/` |

---

## 4. Useful Docker & Docker Compose Commands

### Stack & Container Management
- **List containers and status:**
  ```bash
  docker compose -f srcs/docker-compose.yml ps
  ```
- **Start / stop without rebuilding:**
  ```bash
  docker compose -f srcs/docker-compose.yml up -d
  docker compose -f srcs/docker-compose.yml stop
  ```
- **View logs (all or per service):**
  ```bash
  docker compose -f srcs/docker-compose.yml logs
  docker compose -f srcs/docker-compose.yml logs -f nginx
  ```
- **Open a shell inside a running container:**
  ```bash
  docker exec -it nginx sh
  docker exec -it wordpress bash
  docker exec -it mariadb bash
  ```

### Network & Image Inspection
- **Inspect custom bridge network (`srcs_inception`):**
  ```bash
  docker network ls
  docker network inspect srcs_inception
  ```
- **List built images (matching service names: `nginx`, `wordpress`, `mariadb`):**
  ```bash
  docker images
  ```

---

## 5. Data Persistence & Verification

### Volumes and Host Storage
Two Docker named volumes are configured with `driver_opts` pointing to host directories:

- **`mariadb_data`** → `/home/nanasser/data/mariadb` (mounted to `/var/lib/mysql` in `mariadb`)
- **`wordpress_data`** → `/home/nanasser/data/wordpress` (mounted to `/var/www/html` in `wordpress` and `nginx`)

Inspect volumes with:
```bash
docker volume ls
docker volume inspect mariadb_data
docker volume inspect wordpress_data
```

Because these volumes store data on the host filesystem, WordPress files, posts, users, and comments persist across container restarts (`make down` / `make`) and full VM reboots.

### Verifying MariaDB Contents
1. Enter the `mariadb` container and log in:
   ```bash
   docker exec -it mariadb bash
   mariadb -u root -p
   ```
2. Query the WordPress database:
   ```sql
   SHOW DATABASES;
   USE wordpress_db;
   SHOW TABLES;
   SELECT user_login, user_email FROM wp_users;
   SELECT post_title FROM wp_posts;
   EXIT;
   ```

### Verifying WordPress Users (WP-CLI)
```bash
docker exec -it wordpress wp user list --fields=ID,user_login,roles --allow-root
```

---

## 6. Architecture & Configuration Notes

- **Base Image:** All Dockerfiles build from `debian:bookworm` (penultimate stable Debian release).
- **PID 1 Rule:** Each container runs its main service daemon in the foreground (`nginx`, `php-fpm`, `mariadbd`) with no background daemons (`&`) or infinite loops (`tail -f`, `sleep infinity`).
- **Port & Network Rules:**
  - `network_mode: host`, `links:`, and `--link` are prohibited.
  - Only `nginx` publishes port `443:443` to the host; port `80` is disabled.
  - `wordpress` (`9000`) and `mariadb` (`3306`) are internal to the `srcs_inception` bridge network.
- **Modifying a Service Port:**
  - When changing `mariadb`'s port (`3306`), update both MariaDB's configuration and WordPress's database host/port setting.
  - When changing `wordpress`'s PHP-FPM port (`9000`), update both PHP-FPM's `listen` directive and NGINX's `fastcgi_pass` directive.
  - Rebuild and restart with `make re` to apply the changes.