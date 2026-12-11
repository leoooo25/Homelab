# Terraform — l'infrastructure en code (AT1)

Deux dossiers, deux environnements :

## Ici (`terraform/`) — la PRÉPRODUCTION, sur ma tour
Terraform crée le **réseau Docker** `homelab` que tous mes services partagent. C'est la première
chose à faire, avant `docker compose up`.
```bash
cd terraform
terraform init      # une seule fois : télécharge le provider docker
terraform plan      # montre ce qui va être créé
terraform apply     # crée le réseau "homelab"
terraform destroy   # le supprime
```

## `production/` — la PRODUCTION, un vrai serveur dans le cloud (Hetzner)
Terraform crée **ma clé SSH**, un **pare-feu** (22/80/443 seulement) et un **serveur Ubuntu 24.04**
(`cx23` : 2 processeurs, 4 Go de RAM, en Allemagne → données en Europe, RGPD).
Au premier démarrage, le script `cloud-init.yaml` le configure tout seul :
utilisateur `leo` (pas de root), SSH par clé uniquement, pare-feu `ufw`, `fail2ban`, mises à jour
de sécurité automatiques, Docker, le réseau `homelab` et le code du projet.
```bash
cd terraform/production
read -s TF_VAR_jeton_hetzner && export TF_VAR_jeton_hetzner   # je colle mon jeton (invisible, pas d'historique)
terraform init
terraform plan
terraform apply     # affiche l'IP du serveur et la commande ssh ; la facturation à l'heure commence
terraform destroy   # tout est supprimé, la facturation s'arrête
```
Payé **à l'heure** (~5 €/mois au maximum) : je crée la prod quand j'en ai besoin (démo, captures),
puis je la supprime. Tout étant en code, la recréer prend 2 minutes.

## Ce que je retiens pour l'oral
- **Infrastructure as Code** : mon infra est décrite dans des fichiers, versionnée dans Git,
  reproductible. `apply` crée tout, `destroy` enlève tout, à l'identique.
- **Préprod et prod** : ma tour et le serveur font tourner le **même** `compose.yaml` ; seul le
  `.env` change (domaine et type de certificat). Je teste sur ma tour avant de mettre en production.
- Passer du local au cloud = **changer de provider** (`docker` → `hcloud`), le principe reste le même.
- **Aucun secret dans le code** : le jeton Hetzner passe par une variable `sensitive`, lue dans mon terminal (`read -s`). Les clés SSH
  **publiques** sont dans `production/cles/` (elles ne sont pas secrètes) ; les clés **privées**
  restent sur ma tour et dans un secret GitHub.
