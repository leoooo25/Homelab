# Makefile — des raccourcis pour les commandes de tous les jours
#
# "make" lance la commande voulue. Par exemple "make up" démarre tout.
# C'est juste pour aller plus vite : chaque raccourci est une commande simple.

# Démarre tout le homelab (après avoir créé le réseau avec Terraform).
up:
	docker compose up -d --build

# Arrête tout.
down:
	docker compose down

# Affiche les logs en direct (Ctrl+C pour sortir).
logs:
	docker compose logs -f

# Montre l'état de chaque conteneur.
ps:
	docker compose ps

# Crée le réseau de la plateforme avec Terraform (à faire UNE fois, avant "make up").
infra:
	cd terraform && terraform init && terraform apply

# Supprime le réseau (après "make down").
infra-destroy:
	cd terraform && terraform destroy

# Sauvegarde mes données.
backup:
	./scripts/backup.sh

# Lance les tests de mon appli, avec le Python de son environnement virtuel (app/.venv).
# (Première fois : cd app && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt)
test:
	cd app && .venv/bin/python -m pytest -v

.PHONY: up down logs ps infra infra-destroy backup test
