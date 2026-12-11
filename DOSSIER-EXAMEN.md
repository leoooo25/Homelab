# Fiche examen — ce projet couvre les 3 AT

Cette fiche fait le lien entre mon homelab et les **3 activités types** de mon examen. Pour chaque AT :
ce que je montre, dans quels fichiers, la commande à démontrer en live, et ce que je dois **savoir dire
à l'oral**.

> ⚠️ La source qui fait foi reste la **grille de validation Studi** de mon formateur. Je confronte cette
> fiche à sa grille et j'ajuste si besoin.

---

## AT1 — Automatiser le déploiement d'une infrastructure dans le cloud

**Ce que je montre :** Terraform crée mon infrastructure (le réseau en local, et une vraie machine cloud
dans l'exemple), de façon reproductible.

- **Fichiers :** `terraform/main.tf`, `variables.tf`, `outputs.tf`, et `terraform/production/main.tf` + `cloud-init.yaml`
- **Démo live :**
  ```bash
  cd terraform
  terraform plan      # je montre ce qui va être créé
  terraform apply     # ça crée le réseau
  terraform destroy   # ça l'enlève proprement
  ```
- **Captures pour le dossier :** la sortie de `plan`, de `apply`, et le réseau visible dans `docker network ls`.
- **Ce que je dois savoir expliquer :**
  - *Infrastructure as Code* : mon infra est décrite dans des fichiers, versionnée, reproductible.
  - La différence entre `plan` (montre) et `apply` (fait).
  - Le *state* Terraform : le fichier où Terraform note ce qu'il a créé.
  - Passer du local au cloud = **changer de provider** (`docker` → `hcloud`), même principe.
  - Choix du cloud (situation de recherche) : Azure refusé (blocage du compte), AWS sans crédits,
    Oracle gratuit mais « Out of host capacity » → **Hetzner**, payé à l'heure (quelques centimes :
    je crée la prod pour les démos puis `terraform destroy`). Changer de cloud = changer de provider.
  - Aucun secret dans le code : le jeton Hetzner est une variable `sensitive`, saisie avec `read -s` (jamais écrite) ; seules les clés SSH
    **publiques** sont dans le dépôt.

---

## AT2 — Déployer en continu une application

**Ce que je montre :** mon appli (dossier `app/`) est conteneurisée, testée, construite et publiée
automatiquement, puis déployée avec Docker Compose.

- **Fichiers :** `app/` (mon code + `Dockerfile` + `test_accueil.py`), `compose.yaml`,
  `.github/workflows/ci.yml`
- **Démo live :**
  ```bash
  cd app && pytest -v          # mes tests passent
  docker compose up -d --build # toute la stack démarre
  docker compose ps            # tous les conteneurs tournent
  ```
  + montrer l'onglet **Actions** sur GitHub : la pipeline verte, l'image publiée sur GHCR.
- **Captures pour le dossier :** les tests qui passent, la pipeline verte, l'image dans GHCR, la stack
  en `ps`.
- **Ce que je dois savoir expliquer :**
  - Conteneur vs machine virtuelle (le conteneur partage le noyau, il est léger).
  - Les étapes de ma pipeline : tests → build → push, et pourquoi `needs: tests` (on ne publie jamais
    du code cassé).
  - Le rôle du `Dockerfile` (la recette) et du cache des couches.
  - Pourquoi `--host 0.0.0.0` et le `HEALTHCHECK`.
  - Comment ça se déploie : en prod, Compose tire l'image publiée par la CI au lieu de la construire.

---

## AT3 — Superviser les services déployés

**Ce que je montre :** Prometheus mesure tout, Grafana l'affiche, et une alerte part sur Discord quand
un service tombe.

- **Fichiers :** `monitoring/prometheus.yml`, `monitoring/alertes.yml`, `monitoring/alertmanager.yml`,
  `monitoring/grafana/provisioning/`, et le `/metrics` de mon appli dans `app/accueil.py`
- **Démo live (l'incident, c'est ce qui impressionne) :**
  ```bash
  docker compose stop jellyfin          # je casse un service exprès
  # → sur la page Accueil, le voyant passe au rouge
  # → dans Grafana, "Services en ligne" baisse
  # → après 2 min, l'alerte "ServiceEnPanne" part sur Discord
  docker compose start jellyfin         # je le répare, tout revient au vert
  ```
- **Captures pour le dossier :** le tableau de bord Grafana, une alerte reçue sur Discord, le avant/après.
- **Ce que je dois savoir expliquer :**
  - La chaîne : mon appli expose `/metrics` → Prometheus *scrape* → Grafana affiche → Alertmanager
    alerte.
  - Ce qu'est une métrique (une mesure dans le temps) et une alerte (une condition + une durée `for`).
  - La différence entre « est-ce que ça répond ? » (mon appli, Uptime) et « pourquoi ça va mal ? »
    (Prometheus : CPU, disque, RAM).
  - Pourquoi surveiller **avant** la panne (disque à 85 % → j'agis avant le 100 %).

### Mes indicateurs de qualité de service (CP9)
Caddy mesure **chaque requête des visiteurs** (temps de réponse et code HTTP), séparément pour chaque
site. Prometheus les lit sur le port interne `caddy:2020` (non publié : invisible de l'extérieur).

| Indicateur | Ce qu'il mesure | Objectif | Alerte |
|---|---|---|---|
| **Disponibilité (SLA)** | % du temps où mes services sont en ligne, sur 30 jours | ≥ 99 % (≈ 7 h de panne max par mois) | `ServiceEnPanne`, `CibleInjoignable` |
| **Temps de réponse** | le temps sous lequel répondent 95 % des requêtes (95e centile) | < 1 seconde | `SiteLent` |
| **Taux d'erreurs** | % de réponses 5xx (le serveur a échoué) | < 5 % | `TropDErreurs` |
| **Sécurité** | nombre d'accès refusés (401/403) par minute | pas de pic anormal | (à surveiller sur le graphique) |

- **SLA / SLO**, à savoir dire : le **SLA** est la promesse faite au client (« 99 % de disponibilité ») ;
  l'**indicateur** (SLI) est la mesure réelle ; l'**objectif** (SLO) est le seuil que je me fixe.
- **Pourquoi le 95e centile et pas la moyenne ?** La moyenne cache les visiteurs qui attendent
  longtemps. Le 95e centile dit : « 95 visiteurs sur 100 ont attendu moins que ça ».
- **Pourquoi compter les 401/403 ?** Un pic soudain = quelqu'un essaie de deviner un mot de passe
  (attaque par force brute). En production, fail2ban bloque en plus ces adresses.
- **Test fait :** 5 connexions refusées sur Vaultwarden → le graphique « accès refusés » a bien monté.

---

## Le dossier projet (la narration)

Quand je rédige le dossier projet, je raconte dans cet ordre :
1. **Le besoin** : je veux mes services (films, mots de passe, fichiers) chez moi, fiables et surveillés.
2. **L'architecture** : le schéma du README (Caddy → services → supervision), tout en code.
3. **Les choix techniques** : le tableau « pourquoi chaque techno » du README, une phrase par techno.
4. **La réalisation** : les 3 AT ci-dessus, avec les captures.
5. **Les résultats** : la stack tourne, la CI est verte, une alerte s'est bien déclenchée et résolue.

## Les 10 questions que le jury peut poser (à préparer)
1. Conteneur ou VM, quelle différence ?
2. À quoi sert un reverse proxy ?
3. Que fait Terraform exactement, et c'est quoi le *state* ?
4. Explique ta pipeline CI/CD étape par étape.
5. Comment tu déploies une nouvelle version sans rien casser ?
6. Comment Prometheus récupère les mesures ?
7. Montre-moi une alerte et explique sa condition.
8. Où sont tes secrets, et pourquoi pas dans Git ?
9. Que se passe-t-il si le serveur crashe ? (infra en code + sauvegarde)
10. Si tu devais mettre ça en vrai cloud, tu changes quoi ?
