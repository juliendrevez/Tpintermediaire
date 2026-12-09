# TP Bilan SISR : WordPress + Zabbix avec Docker

Déploiement automatisé de deux services conteneurisés sur une VM Debian :

| Service   | Rôle                               | Port | URL                         |
|-----------|------------------------------------|------|-----------------------------|
| WordPress | Site web (CMS) + base MariaDB 11   | 8080 | `http://<IP_VM>:8080`       |
| Zabbix 7.0| Supervision (serveur, web, agent)  | 8081 | `http://<IP_VM>:8081`       |

Le projet permet, à partir d'une VM Debian vierge, d'installer Docker et Docker Compose
(dernières versions) puis de déployer WordPress et Zabbix en trois commandes.

---

## 1. Architecture

```
                         VM Debian (192.168.20.25, Proxmox)
 ┌───────────────────────────────────────────────────────────────────────┐
 │                                                                       │
 │   :8080 ──► wp_app (WordPress) ───► wp_db (MariaDB 11)                │
 │                                                                       │
 │   :8081 ──► zabbix_web (nginx) ──┐                                    │
 │   :10051 ─► zabbix_server ───────┼──► zabbix_db (MariaDB 11)          │
 │             zabbix_agent ────────┘                                    │
 │                                                                       │
 └───────────────────────────────────────────────────────────────────────┘
```

Chaque stack possède son propre réseau Docker et ses propres volumes persistants :
`wp_db_data`, `wp_data`, `zabbix_db_data`.

## 2. Structure du dépôt

```
tp-bilan-sisr/
├── README.md               # Ce document
├── install-docker.sh       # Installation de Docker Engine + Docker Compose
├── deploy.sh               # Démarrage de WordPress + Zabbix et vérifications
├── docker-compose.yml      # Stack WordPress (wp_app + wp_db)
├── .env.example            # Modèle de variables (mots de passe)
├── .gitignore              # Exclut le fichier .env
├── docs/
│   └── images/             # Captures d'écran utilisées dans ce README
└── zabbix/
    └── docker-compose.yml  # Stack Zabbix (db, server, web, agent)
```

## 3. Prérequis

- VM **Debian** (ou Ubuntu) avec un accès **root / sudo**.
- Accès Internet (téléchargement de Docker et des images).
- Ports **8080**, **8081** et **10051** libres sur la VM.
- Ressources conseillées : 2 vCPU, 4 Go de RAM, 20 Go de disque.
- Paquet `git` :
  ```bash
  sudo apt update && sudo apt install -y git curl
  ```

## 4. Installation rapide

```bash
# 1. Récupérer le projet
git clone https://github.com/<votre-utilisateur>/tp-bilan-sisr.git
cd tp-bilan-sisr

# 2. Installer Docker et Docker Compose (dernières versions)
sudo ./install-docker.sh

# 3. (Optionnel) Personnaliser les mots de passe
cp .env.example .env
nano .env

# 4. Déployer WordPress + Zabbix
./deploy.sh
```

> Si `docker` est refusé pour votre utilisateur après l'étape 2, déconnectez-vous
> puis reconnectez-vous (ajout au groupe `docker`), ou lancez `./deploy.sh` avec `sudo`.

### Ce que fait chaque script

**`install-docker.sh`**
1. Vérifie que le système est Debian/Ubuntu et que le script est lancé en root.
2. Supprime les anciens paquets Docker non officiels.
3. Ajoute la clé GPG et le dépôt officiels de Docker.
4. Installe `docker-ce`, `docker-compose-plugin` et `docker-buildx-plugin`.
5. Crée l'alias `docker-compose` (qui appelle `docker compose`).
6. Ajoute l'utilisateur au groupe `docker`.
7. Teste l'installation avec `docker run hello-world`.

**`deploy.sh`**
1. Crée le fichier `.env` depuis `.env.example` s'il n'existe pas.
2. Démarre la stack WordPress puis la stack Zabbix.
3. Attend la fin de l'initialisation de la base Zabbix.
4. Vérifie que les ports 8080 et 8081 répondent.

## 5. Déroulé de l'installation (captures d'écran)

Les captures ci-dessous montrent le déroulé complet réalisé sur la VM Debian,
dans l'ordre de la procédure de la section 4.

### 5.1 Installation de Docker et Docker Compose

Exécution de `sudo ./install-docker.sh` : ajout du dépôt officiel, installation de
Docker Engine et du plugin Compose, puis test avec `hello-world`.

<img width="1280" height="441" alt="1" src="https://github.com/user-attachments/assets/fc2a15d8-65a8-45a3-a252-fbd74fdce72f" />


### 5.2 Déploiement de WordPress

Contenu du fichier `docker-compose.yml` de la stack WordPress (`wp_app` + `wp_db`) :

<img width="537" height="826" alt="2" src="https://github.com/user-attachments/assets/d34e321e-34fd-4960-8918-6047a6903f52" />


Téléchargement des images (`wordpress:latest`, `mariadb:11`) et création des conteneurs :

<img width="566" height="112" alt="2 5" src="https://github.com/user-attachments/assets/94fe22e3-4a11-487d-b977-b3d144e7d620" />


### 5.3 Déploiement de Zabbix

Contenu du fichier `zabbix/docker-compose.yml` de la stack Zabbix
(base, serveur, interface web, agent) :

<img width="462" height="757" alt="3" src="https://github.com/user-attachments/assets/8f6e2443-be35-4900-98d2-df2764e75e63" />


### 5.4 Vérification : WordPress fonctionne

Page d'installation de WordPress accessible sur `http://<IP_VM>:8080` :

<img width="1440" height="1010" alt="4" src="https://github.com/user-attachments/assets/ef1e8efe-690b-4fdc-8902-ccd9adf90d28" />


### 5.5 Vérification : Zabbix fonctionne

Interface Zabbix accessible sur `http://<IP_VM>:8081`, connexion réussie avec le tableau de bord :

<img width="1916" height="955" alt="5" src="https://github.com/user-attachments/assets/cc0d9187-1e0b-4757-8e1b-474793ac5be8" />


## 6. Premier démarrage : à lire

**Le premier démarrage de Zabbix est long (3 à 10 minutes).**
Le serveur importe le schéma, les templates et les images dans la base.
Pendant ce temps, l'interface web peut afficher « Database error ».

- **Ne redémarrez pas** Docker, les conteneurs ni la VM pendant cette phase : une
  interruption laisse une base à moitié importée (voir *Dépannage*).
- `deploy.sh` attend automatiquement la fin de l'import.

## 7. Accès aux services

### WordPress : `http://<IP_VM>:8080`
Au premier accès, l'assistant d'installation demande la langue, le titre du site et
un compte administrateur. La connexion à la base est déjà configurée.

### Zabbix : `http://<IP_VM>:8081`

| Champ        | Valeur par défaut |
|--------------|-------------------|
| Utilisateur  | `Admin`           |
| Mot de passe | `zabbix`          |

Changez ce mot de passe dès la première connexion :
*Users → Users → Admin → Change password*.

### Rattacher l'agent à l'hôte « Zabbix server »
Pour que l'hôte par défaut soit supervisé (icône ZBX verte) :

1. *Data collection → Hosts → Zabbix server → Interfaces*
2. Interface **Agent** : *Connect to* = **DNS**, *DNS name* = `zabbix-agent`, *Port* = `10050`
3. Cliquer sur **Update**, puis patienter 1 à 2 minutes.

## 8. Vérifications

```bash
# Conteneurs
docker ps

# Réponses HTTP (200 ou 302 attendus)
curl -sI http://localhost:8080 | head -n1
curl -sI http://localhost:8081 | head -n1

# La base Zabbix est bien peuplée (2 utilisateurs : Admin et guest)
set -a; . ./.env; set +a
docker exec zabbix_db mariadb -uroot -p"$ZBX_DB_ROOT_PASSWORD" "$ZBX_DB_NAME" \
  -e "SELECT username FROM users;"
```

Attendu : 6 conteneurs `Up` (`wp_app`, `wp_db`, `zabbix_db`, `zabbix_server`,
`zabbix_web`, `zabbix_agent`), `zabbix_db`, `wp_db` et `zabbix_web` en `healthy`.

## 9. Exploitation

Les commandes de la stack WordPress se lancent à la racine du projet, celles de Zabbix
dans le dossier `zabbix/` avec `--env-file ../.env`.

```bash
# --- WordPress (à la racine) ---
docker compose ps
docker compose logs -f wp_app
docker compose restart
docker compose down              # arrêt (les données sont conservées)

# --- Zabbix (dans zabbix/) ---
cd zabbix
docker compose --env-file ../.env ps
docker compose --env-file ../.env logs -f zabbix-server
docker compose --env-file ../.env restart zabbix-web
docker compose --env-file ../.env down
```

### Mise à jour des images
```bash
docker compose pull && docker compose up -d
cd zabbix && docker compose --env-file ../.env pull && docker compose --env-file ../.env up -d
```

### Sauvegarde des bases
```bash
set -a; . ./.env; set +a
docker exec wp_db mariadb-dump -uroot -p"$WP_DB_ROOT_PASSWORD" "$WP_DB_NAME" > wordpress.sql
docker exec zabbix_db mariadb-dump -uroot -p"$ZBX_DB_ROOT_PASSWORD" "$ZBX_DB_NAME" > zabbix.sql
```

### Restauration
```bash
docker exec -i wp_db mariadb -uroot -p"$WP_DB_ROOT_PASSWORD" "$WP_DB_NAME" < wordpress.sql
```

### Réinitialisation complète (supprime TOUTES les données)
```bash
docker compose down -v
cd zabbix && docker compose --env-file ../.env down -v
```

## 10. Dépannage

### Zabbix affiche « Database error »
Le plus souvent, l'import initial a été interrompu (coupure réseau, redémarrage de Docker).
On reconnaît ce cas à la table `users` vide :

```bash
docker exec zabbix_db mariadb -uroot -p"$ZBX_DB_ROOT_PASSWORD" "$ZBX_DB_NAME" \
  -e "SELECT COUNT(*) FROM users;"      # 0 = import incomplet
```

1. **Vérifier si l'import tourne encore** (la base se remplit pendant plusieurs minutes) :
   ```bash
   docker exec zabbix_db mariadb -uroot -p"$ZBX_DB_ROOT_PASSWORD" -e "SHOW FULL PROCESSLIST;"
   ```
   Une requête `insert into ...` en cours = l'import progresse, il suffit d'attendre.
2. **Si l'import est bloqué**, réimporter le SQL officiel de l'image :
   ```bash
   cd zabbix
   docker compose --env-file ../.env stop zabbix-server zabbix-web
   docker exec zabbix_db mariadb -uroot -p"$ZBX_DB_ROOT_PASSWORD" -e "
     DROP DATABASE IF EXISTS $ZBX_DB_NAME;
     CREATE DATABASE $ZBX_DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
     GRANT ALL PRIVILEGES ON $ZBX_DB_NAME.* TO '$ZBX_DB_USER'@'%';
     SET GLOBAL log_bin_trust_function_creators = 1;"
   docker run --rm --entrypoint sh zabbix/zabbix-server-mysql:alpine-7.0-latest \
     -c 'zcat /usr/share/doc/zabbix-server-mysql/create.sql.gz' \
     | docker exec -i zabbix_db mariadb -uroot -p"$ZBX_DB_ROOT_PASSWORD" "$ZBX_DB_NAME"
   docker compose --env-file ../.env up -d
   ```
   Le fichier SQL se trouve dans l'image sous forme d'archive :
   `/usr/share/doc/zabbix-server-mysql/create.sql.gz`.

### Messages « became not supported » dans les logs du serveur Zabbix
Normal : certains processus optionnels (SNMP trapper, IPMI, VMware, Java poller, etc.)
ne sont pas activés dans l'image Docker. Cela n'affecte pas le fonctionnement.

### L'hôte « Zabbix server » est en erreur (ZBX rouge)
Voir la section *Rattacher l'agent* ci-dessus.

### Pas d'accès Internet / pull impossible
Vérifier la route par défaut et le DNS de la VM, puis relancer Docker :
```bash
ip route | grep default
cat /etc/resolv.conf
ping -c2 1.1.1.1 && ping -c2 hub.docker.com
sudo systemctl restart docker
```

### Port déjà utilisé
```bash
sudo ss -tlnp | grep -E ':(8080|8081|10051)\b'
```

## 11. Sécurité

- Les mots de passe sont dans `.env`, **exclu de Git** : seul `.env.example` est publié.
- Changer **tous** les mots de passe de `.env` avant toute mise en production.
- Changer le mot de passe `Admin / zabbix` de Zabbix dès la première connexion.
- Limiter l'accès aux ports 8080, 8081 et 10051 avec le pare-feu de la VM ou de Proxmox.

## 12. Technologies

Debian · Proxmox · Docker Engine · Docker Compose · WordPress · MariaDB 11 · Zabbix 7.0

---

*TP Bilan BTS SIO option SISR.*
