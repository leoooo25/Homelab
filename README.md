# Mon Homelab

Mon cloud personnel, auto-hébergé : mes films et séries, mes mots de passe et mes fichiers, le tout
chez moi, dans des conteneurs Docker, surveillé et sauvegardé. C'est un **projet DevOps complet** : il
couvre les 3 activités de mon examen (infra en code, déploiement continu, supervision).

> Lis ce README en entier une fois. Il explique **tout** le projet et comment le lancer. La fiche
> `DOSSIER-EXAMEN.md` fait le lien précis avec les AT1/AT2/AT3 et mes points d'oral.

---

## 1. À quoi ça sert, concrètement

| Service | Ce que je fais avec | Adresse |
|---|---|---|
| **Accueil** | ma page de départ, avec un voyant par service (c'est **mon appli maison**) | accueil.homelab.lan |
| **Jellyfin** | regarder mes films, séries et animés | jellyfin.homelab.lan |
| **Vaultwarden** | mes mots de passe (via les applis Bitwarden) | vault.homelab.lan |
| **Nextcloud** | mes fichiers, synchronisés PC ↔ téléphone | fichiers.homelab.lan |
| **Grafana** | les graphiques de santé de mon serveur | grafana.homelab.lan |
| **Prometheus** | les mesures brutes, les cibles et l'état des alertes | prometheus.homelab.lan |

Derrière, il y a aussi **Caddy** (la porte d'entrée HTTPS), **Prometheus** (qui mesure tout),
**Alertmanager** (qui me prévient sur Discord), **cAdvisor** et **node-exporter** (qui mesurent les
conteneurs et la machine).

## 2. L'architecture (le schéma à savoir redessiner)

```
  Mon navigateur
       │  https://jellyfin.homelab.lan ...
       ▼
  ┌─────────── Caddy (reverse proxy + HTTPS) ───────────┐
  │     ├── Accueil (mon appli : page + /health + /metrics)
  │     ├── Jellyfin        (films, séries, animés)
  │     ├── Vaultwarden     (mots de passe)
  │     ├── Nextcloud ── PostgreSQL   (fichiers)
  │     └── Grafana ── Prometheus ── Alertmanager → Discord
  │                        ▲   ▲
  │          node-exporter ┘   └ cAdvisor (+ /metrics de mon appli)
  └──────────────────────────────────────────────────────┘
       Tous ces conteneurs se parlent sur le réseau "homelab",
       créé par Terraform. Tout est décrit en code, dans Git.
```

Idée clé : **tout est du code**. Si le serveur disparaît, je relance `terraform apply` puis
`docker compose up`, je restaure la sauvegarde, et tout revient à l'identique.

## 3. Les technos, et pourquoi chacune

| Techno | Son rôle | Pourquoi elle, et à quel AT |
|---|---|---|
| **Docker + Compose** | chaque service dans un conteneur isolé, tout décrit dans `compose.yaml` | le standard de la conteneurisation — **AT2** |
| **Mon appli Flask** | la page d'accueil + expose l'état des services en `/metrics` | mon code à moi, testé et déployé — **AT2 / AT3** |
| **Caddy** | une adresse propre + HTTPS automatique pour chaque service | plus simple que Nginx, HTTPS en 3 lignes |
| **GitHub Actions** | à chaque push : tests → build → publication de l'image | la pipeline CI/CD — **AT2** |
| **Terraform** | crée le réseau (local) et le vrai serveur de production (Hetzner) | infra en code, reproductible — **AT1** |
| **Prometheus** | collecte les mesures toutes les 15 s | le standard des métriques — **AT3** |
| **Grafana** | affiche les mesures en graphiques | le standard des tableaux de bord — **AT3** |
| **Alertmanager** | envoie les alertes (Discord) quand ça va mal | je suis prévenu avant la panne — **AT3** |
| **tar + cron (backup.sh)** | sauvegarde mes données chaque jour | une sauvegarde, c'est non négociable |

## 4. L'arborescence du projet

```
Homelab/
├── compose.yaml        TOUS les services en un fichier (la pièce centrale)
├── .env.example        le modèle de mes réglages (je copie en .env)
├── Makefile            des raccourcis : make up, make down, make backup...
├── app/                MON appli (page d'accueil + /health + /metrics)
│   ├── accueil.py        le code (très simple : Flask + requests)
│   ├── templates/        la page HTML
│   ├── Dockerfile        la recette de l'image
│   └── test_accueil.py   les tests (lancés par la CI)
├── caddy/Caddyfile     le reverse proxy (qui envoie où)
├── monitoring/         Prometheus, Alertmanager, les alertes, Grafana
├── terraform/          l'infra en code (réseau local + serveur de production)
├── kubernetes/         mon appli sur Kubernetes (test local avec Minikube)
├── scripts/backup.sh   la sauvegarde
└── .github/workflows/  la pipeline CI/CD
```

---

## 5. Comment je lance tout (les étapes, dans l'ordre)

### Étape 0 — Ce qu'il me faut
Docker + Docker Compose, Terraform. (Déjà installés sur ma machine.)

### Étape 1 — Mes réglages
```bash
cd ~/Documents/projects/Homelab/Homelab
cp .env.example .env
chmod 600 .env                # lisible par moi seul
```
J'ouvre `.env` et je remplis mes vraies valeurs. Pour les jetons/mots de passe, je génère du solide :
```bash
openssl rand -hex 24         # un mot de passe aléatoire (48 caractères, sans caractère spécial)
```

### Étape 2 — Les adresses locales
Mon PC doit savoir que `*.homelab.lan` pointe vers lui. J'ajoute **une ligne** à `/etc/hosts` :
```bash
echo "127.0.0.1 accueil.homelab.lan jellyfin.homelab.lan vault.homelab.lan fichiers.homelab.lan grafana.homelab.lan prometheus.homelab.lan" | sudo tee -a /etc/hosts
```

### Étape 3 — L'infrastructure (Terraform, AT1)
```bash
make infra
# équivaut à : cd terraform && terraform init && terraform apply
```
Terraform crée le réseau `homelab` sur lequel tout va tourner.

### Étape 4 — Les services (Docker Compose, AT2)
```bash
make up
# équivaut à : docker compose up -d --build
```
La première fois, Docker télécharge les images (quelques minutes). Ensuite c'est instantané.

### Étape 4 bis — Les tests de mon appli (une seule fois : créer l'environnement Python)
```bash
cd app && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt && cd ..
make test
```

### Étape 5 — J'utilise mon homelab
J'ouvre **https://accueil.homelab.lan** (le navigateur affichera un avertissement HTTPS la première
fois : c'est normal, c'est mon certificat perso → « Continuer »). De là, j'accède à tout.
- Jellyfin : je crée mon compte, j'ajoute ma bibliothèque `/media`.
- Vaultwarden : je crée mon compte, j'installe l'extension Bitwarden.
- Nextcloud : je crée mon compte admin.
- Grafana : je me connecte avec `admin` + mon `GRAFANA_PASSWORD`, mon tableau de bord est déjà là
  (état des services, CPU, RAM, et en bas : disponibilité, temps de réponse, erreurs, accès refusés).

### Étape 6 — Les sauvegardes
```bash
make backup           # une sauvegarde maintenant
```
Pour la faire chaque jour à 10h30 (ma tour est allumée à cette heure-là), j'ajoute une ligne à `crontab -e` :
```
30 10 * * * /home/souktani/Documents/projects/Homelab/Homelab/scripts/backup.sh >> /home/souktani/homelab-backups/backup.log 2>&1
```
Une sauvegarde ne compte que si on sait la **restaurer** : je l'ai testée en décompressant une archive
dans un volume de test (`docker volume create test-restauration`).

### Étape 7 — GitHub et la CI/CD (AT2)
Je crée un repo GitHub (le `.env` et `media/` ne partent pas, grâce au `.gitignore`), je pousse, et la
pipeline `.github/workflows/ci.yml` se lance toute seule : tests → build → publication de l'image.

### Étape 8 — Les alertes Discord (AT3)
Dans un salon Discord : Modifier le salon → Intégrations → Webhooks → copier l'URL. Cette URL est un
**secret** : je la colle telle quelle dans le fichier `monitoring/discord_webhook_url` (ignoré par Git),
jamais dans `alertmanager.yml`.
```bash
nano monitoring/discord_webhook_url
chmod 644 monitoring/discord_webhook_url   # Alertmanager tourne en "nobody" : il doit pouvoir le lire
docker compose up -d alertmanager
```
Quand un service tombe (ou que Prometheus n'arrive plus à lire une cible), je suis prévenu sur Discord.

### Étape 9 — La production dans le cloud (AT1 + AT2)
Ma tour est la **préproduction** : j'y teste tout. La **production** est un serveur Hetzner (payé à l'heure) créé par
Terraform, qui fait tourner le **même** `compose.yaml`.
1. Une clé SSH réservée à la CI (déjà créée) : `~/.ssh/homelab_deploy` ; sa partie publique est dans
   `terraform/production/cles/deploiement.pub`.
2. Créer le serveur : voir `terraform/README.md` (jeton Hetzner, puis `terraform apply` dans `terraform/production`).
3. Sur le serveur (`ssh leo@IP`) : `cd Homelab`, créer le `.env` (avec `DOMAINE=` mon domaine et
   `CADDY_TLS=` mon e-mail), le fichier `monitoring/discord_webhook_url`, `mkdir media`, puis
   `docker compose up -d`.
4. Dans GitHub (Settings → Secrets and variables → Actions) : la variable `PROD_IP` et le secret
   `PROD_CLE_SSH` (le contenu de `~/.ssh/homelab_deploy`).

Ensuite, chaque `git push` sur `main` : tests → image publiée sur GHCR → **la production se met à
jour toute seule**. C'est le déploiement continu.

### Étape 10 — Kubernetes, en test local (AT2)
Mon homelab tourne avec Compose : sur une seule machine, ça suffit. `kubernetes/accueil.yaml` prépare la suite :
mon appli accueil, en 2 copies, dans Minikube (un Kubernetes de test sur ma tour).
```bash
minikube start
kubectl apply -f kubernetes/accueil.yaml
kubectl get pods                       # 2 copies "Running"
minikube stop                          # j'éteins quand j'ai fini
```
Dans Minikube, l'appli affiche tous les services « Hors ligne » : c'est normal, ils tournent dans Compose,
sur un autre réseau.

### Pour tout arrêter
```bash
make down             # arrête les services
make infra-destroy    # supprime le réseau
```

---

## 6. Les commandes de tous les jours

| Je veux… | Commande |
|---|---|
| tout démarrer | `make up` |
| tout arrêter | `make down` |
| voir les logs | `make logs` |
| l'état des conteneurs | `make ps` |
| sauvegarder | `make backup` |
| lancer les tests de l'appli | `make test` |

## 7. Les règles de sécurité (je les respecte toujours)
- **Jamais** de `.env`, de mot de passe ou de dossier `media/` sur GitHub (le `.gitignore` s'en charge).
- Les secrets passent par le `.env` (pour Compose) et par des variables (pour Terraform).
- Vaultwarden contient mes **vrais** mots de passe : il est sauvegardé dès le premier jour.
- Le webhook Discord est un secret : il vit dans `monitoring/discord_webhook_url` (ignoré par Git).
- Seul Caddy publie des ports (80/443) : tous les autres services sont cachés sur le réseau privé.
- Chaque conteneur a une **limite de RAM et de CPU** (`mem_limit`, `cpus`) : un service qui s'emballe
  est arrêté seul, il ne fait pas tomber toute la machine.
- Jellyfin lit mes films en **lecture seule** (`:ro`) : moindre privilège.

## 8. Pour l'examen
Ce projet couvre **AT1** (Terraform/infra), **AT2** (Docker + CI/CD + déploiement), **AT3**
(Prometheus/Grafana/alertes). Le détail point par point, avec mes réponses d'oral, est dans
**`DOSSIER-EXAMEN.md`**.
