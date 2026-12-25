*This project has been created as part of the 42 curriculum by nanasser.*

# Inception.ISO
"sometimes I either love life or hate life. And right now I don't feel like choosing I just wanna move on and live 😭️"

## Description

**Inception** is a system administration project that builds a small, multi-service web infrastructure using **Docker** and **Docker Compose** inside a virtual machine.

The goal is to containerize three interconnected services—**NGINX**, **WordPress with PHP-FPM**, and **MariaDB**—each running in its own dedicated container built from custom `Dockerfile`s based on the penultimate stable version of Debian (`debian:bookworm`). Only NGINX is exposed to the outside world over **HTTPS (port 443)** using a TLSv1.2/v1.3 certificate, while WordPress and MariaDB communicate securely over an isolated custom Docker bridge network and store persistent data in Docker named volumes.

- **NGINX** (`nginx`): The sole entry point to the stack, listening on port `443` only with TLSv1.2/TLSv1.3 and a self-signed certificate. Serves static assets directly and forwards `.php` requests over FastCGI to `wordpress:9000`.
- **WordPress + PHP-FPM** (`wordpress`): Runs PHP-FPM in the foreground (PID 1) on internal port `9000` to execute WordPress PHP code and communicate with MariaDB over port `3306`.
- **MariaDB** (`mariadb`): Runs `mariadbd` in the foreground (PID 1) on internal port `3306`, storing all WordPress data (posts, users, comments, options) persistently.

### Project Structure

```text
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/                # Ignored by Git; holds local secret files
└── srcs/
    ├── .env                # Ignored by Git; holds non-sensitive config
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   └── tools/
        ├── nginx/
        │   ├── Dockerfile
        │   ├── conf/
        │   └── tools/
        └── wordpress/
            ├── Dockerfile
            ├── conf/
            └── tools/
```

---

## Project Description

This project uses **Docker** and **Docker Compose** to separate each service into its own lightweight container, connected via a custom bridge network (`srcs_inception`). All service images are built locally from `debian:bookworm` rather than pulled as prebuilt service images from Docker Hub, and each container runs its primary daemon in the foreground as PID 1 so Docker accurately tracks service health and restarts on failure.

### Main Design Choices

- **Repository Layout:** Root holds the `Makefile` and documentation (`README.md`, `USER_DOC.md`, `DEV_DOC.md`), while all container configurations, Dockerfiles, and scripts live inside `srcs/`.
- **Minimal Exposure:** Only NGINX publishes a port (`443:443`) to the host; port `80` is disabled, and `wordpress` (`9000`) and `mariadb` (`3306`) are reachable only inside the `srcs_inception` bridge network.
- **Persistence:** Named volumes (`wordpress_data`, `mariadb_data`) use `driver_opts` to store data under `/home/nanasser/data/wordpress` and `/home/nanasser/data/mariadb` so site content survives container restarts and VM reboots.
- **Security & Git Hygiene:** Non-sensitive settings reside in `srcs/.env` (excluded from Git), while passwords are stored in local `secrets/` files and mounted into containers at `/run/secrets/`.

### Key Comparisons

#### Virtual Machines vs Docker
| Feature | Virtual Machines (VMs) | Docker Containers |
|---|---|---|
| **Kernel** | Runs a full guest OS with its own kernel | Shares the host OS kernel |
| **Overhead** | Heavy (GBs of disk/RAM, slower boot) | Lightweight (MBs, starts in seconds) |
| **Isolation** | Hardware-level via a hypervisor | Process/namespace-level isolation |
| **Use Case** | Running different OS kernels or full VM isolation | Fast, reproducible, isolated application services |

#### Secrets vs Environment Variables
| Feature | Docker Secrets | Environment Variables (`.env`) |
|---|---|---|
| **Storage** | Mounted as read-only files under `/run/secrets/` | Passed into container process environment |
| **Visibility** | Harder to leak accidentally via logs or `docker inspect` | Visible via `docker inspect` and `env` |
| **Best For** | Passwords, keys, and sensitive credentials | Non-sensitive config (`DOMAIN_NAME`, usernames, DB name) |

#### Docker Network vs Host Network
| Feature | Custom Docker Bridge Network (`srcs_inception`) | Host Network (`network_mode: host`) |
|---|---|---|
| **Isolation** | Containers have isolated network namespaces | Containers share the host's network stack directly |
| **Service Discovery** | Built-in DNS resolves service names (`mariadb`, `wordpress`) | No automatic container DNS by service name |
| **Security** | Only explicitly published ports (`443`) are exposed | Every listening port binds directly on the host |

#### Docker Volumes vs Bind Mounts
| Feature | Docker Named Volumes | Bind Mounts |
|---|---|---|
| **Management** | Managed by Docker (`docker volume ls/inspect`) | Directly tied to an arbitrary host path |
| **Portability** | Easier to back up, inspect, and manage cleanly | Depends on exact host directory structure |
| **Inception Setup** | Uses named volumes backed by `/home/nanasser/data/` via `driver_opts` | Avoids raw unmanaged host path mounts in service definitions |

---

## Instructions

### Prerequisites
- A Linux virtual machine with **Docker**, **Docker Compose**, and **Make** installed.
- Local domain resolution configured in `/etc/hosts` pointing `127.0.0.1` to `nanasser.42.fr`.

### Setup
1. Clone the repository and enter the project root.
2. Create `srcs/.env` with your non-sensitive configuration variables (`DOMAIN_NAME`, `MYSQL_DATABASE`, `MYSQL_USER`, `WP_TITLE`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL`, `WP_USER_ROLE`).
    - *Note:* `WP_ADMIN_USER` must **not** contain `admin` or `Admin`.
3. Create the required secret files inside `secrets/` (excluded from Git) containing the database root password, database user password, WordPress admin password, and WordPress user password.

### Execution
- **Build and start the stack:**
  ```bash
  make
  ```
- **Stop containers (preserving data):**
  ```bash
  make down
  ```
- **Rebuild and restart:**
  ```bash
  make re
  ```
- **Full cleanup (removes containers, images, volumes, and data):**
  ```bash
  make fclean
  ```

### Accessing the Site
- **Website:** `https://nanasser.42.fr` *(accept the self-signed certificate warning)*
- **WordPress Login:** `https://nanasser.42.fr/wp-login.php`
- **Admin Dashboard:** `https://nanasser.42.fr/wp-admin`

---

## Resources
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Specification](https://docs.docker.com/compose/compose-file/)
- [NGINX Documentation (SSL/TLS & FastCGI)](https://nginx.org/en/docs/)
- [PHP-FPM Documentation](https://www.php.net/manual/en/install.fpm.php)
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/)
- [WP-CLI Command Reference](https://developer.wordpress.org/cli/commands/)
- [Docker vs Docker compose simplified](https://medium.com/@ShantKhayalian/docker-vs-docker-compose-simple-and-fun-explanation-4811582127f7)
- [Docker networking](https://medium.com/edureka/docker-networking-1a7d65e89013)
- [The overview of the concepts involved in this project](https://github.com/azedineouhadou/inception-42#docker)

### Use of AI
AI was used as a study and documentation assistant to:
- Clarify Docker concepts.
- Review subject sheet criteria.
- Help draft and structure project documentation reviewed and modified by me (`README.md`, `USER_DOC.md`, `DEV_DOC.md`).