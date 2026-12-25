# User Documentation (`USER_DOC.md`)

This document explains how to start, stop, access, and manage the **Inception** WordPress infrastructure as an end user or administrator.

---

## 1. Services Provided by the Stack

The infrastructure runs three interconnected Docker containers:

- **NGINX (`nginx`):** The web server and sole entry point to the site. It listens exclusively on **HTTPS (port 443)** using a self-signed TLSv1.2/TLSv1.3 certificate and forwards PHP requests to WordPress.
- **WordPress + PHP-FPM (`wordpress`):** Runs the WordPress application and executes PHP code on internal port `9000`.
- **MariaDB (`mariadb`):** The database server storing all website data (posts, pages, comments, users, and settings) on internal port `3306`.

---

## 2. Starting and Stopping the Project

Run all commands from the **root directory** of the repository:

- **Start (and build if needed):**
  ```bash
  make
  ```
- **Stop containers (keeps all WordPress and database data intact):**
  ```bash
  make down
  ```
- **Restart and rebuild containers:**
  ```bash
  make re
  ```

---

## 3. Accessing the Website and Administration Panel

Ensure `/etc/hosts` maps `127.0.0.1` to `nanasser.42.fr`. Because the site uses a self-signed SSL/TLS certificate, your browser will display a security warning the first time you visit—accept/proceed to continue.

- **Main Website:** `https://nanasser.42.fr`
- **WordPress Login Page:** `https://nanasser.42.fr/wp-login.php`
- **Administration Dashboard:** `https://nanasser.42.fr/wp-admin`

> **Note:** HTTP (`http://nanasser.42.fr`, port `80`) is disabled and will not connect. Always use `https://`.

### User Accounts
- **Administrator Account (`nanasser`):** Used to manage the site, edit pages/posts, change themes, and administer users via `/wp-admin`.
- **Regular User Account (`wp_editor`):** A non-administrator account (`author` role) used for regular tasks such as leaving comments on posts.

---

## 4. Locating and Managing Credentials

To keep the repository secure, **no passwords are stored in Git**. Credentials and configuration are separated into two locations:

- **Non-sensitive configuration (`srcs/.env`):**
  Contains the domain name (`DOMAIN_NAME`), database name (`MYSQL_DATABASE`), database user (`MYSQL_USER`), site title (`WP_TITLE`), usernames (`WP_ADMIN_USER`, `WP_USER`), emails, and user role.
- **Sensitive passwords (`secrets/`):**
  Contains plain-text secret files mounted into the containers under `/run/secrets/` at runtime:
  - Database root password
  - Database user password
  - WordPress administrator password
  - WordPress regular user password

### Updating Credentials
1. Edit the corresponding value in `srcs/.env` (for usernames/emails/database names) or in the matching file inside `secrets/` (for passwords).
2. Restart the stack so the containers pick up the updated files:
   ```bash
   make re
   ```
   *(Note: If you change the initial WordPress admin username, database name, or database credentials on an already-initialized database, you must reset the volumes with `make fclean && make` for the changes to take effect from scratch.)*

---

## 5. Checking That Services Are Running Correctly

You can verify that all containers, networks, and data are healthy with these commands:

- **Check running containers:**
  ```bash
  docker compose -f srcs/docker-compose.yml ps
  ```
  *(All three services—`nginx`, `wordpress`, and `mariadb`—should show status `Up`.)*

- **Check container logs if something fails:**
  ```bash
  docker compose -f srcs/docker-compose.yml logs nginx
  docker compose -f srcs/docker-compose.yml logs wordpress
  docker compose -f srcs/docker-compose.yml logs mariadb
  ```

- **Verify WordPress users exist:**
  ```bash
  docker exec -it wordpress wp user list --fields=ID,user_login,roles --allow-root
  ```

- **Verify HTTPS-only access:**
  - Opening `http://nanasser.42.fr` should fail to connect.
  - Opening `https://nanasser.42.fr` should load the configured WordPress site (not the installation wizard).