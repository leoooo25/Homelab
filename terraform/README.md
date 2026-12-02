# Terraform — l'infrastructure en code (AT1)

Deux dossiers, deux niveaux :

## Ici (local) — ce que je lance vraiment
Terraform crée le **réseau Docker** que tous mes services partagent. C'est la première
chose à faire, avant `docker compose up`.
```bash
cd terraform
terraform init      # une seule fois : télécharge le provider
terraform plan      # montre ce qui va être créé
terraform apply     # crée le réseau "homelab"
terraform destroy   # le supprime
```

## `cloud-exemple/` — la version "vrai serveur"
Le même principe, mais pour créer une **vraie machine dans le cloud** (Hetzner) avec son
pare-feu, qui installe Docker toute seule. Je ne l'applique pas pour l'examen (ça coûte
de l'argent et demande un compte), mais le code est complet : **je sais l'expliquer**.

## Ce que je retiens pour l'oral
- **Infrastructure as Code** : mon infra est décrite dans des fichiers, versionnée dans Git,
  reproductible. `apply` crée tout, `destroy` enlève tout, à l'identique.
- Passer du local au cloud = **changer de provider** (`docker` → `hcloud`), le principe reste le même.
- Les secrets (le jeton) ne sont **jamais** écrits en dur : ils passent par une variable `sensitive`.
