# accueil.py — la petite appli maison de mon homelab
#
# Elle fait 3 choses simples :
#   1. "/"         : une page web qui liste mes services avec un voyant vert/rouge
#   2. "/health"   : répond "ok" (sert à Docker et à la supervision pour savoir que l'appli est vivante)
#   3. "/metrics"  : expose, au format Prometheus, l'état de chaque service (1 = en ligne, 0 = en panne)
#
# C'est VOLONTAIREMENT très simple : du Flask + des requêtes HTTP, rien d'autre.
# C'est MON application dans le projet : c'est elle que la CI construit et déploie (AT2),
# et c'est elle que Prometheus interroge pour les alertes (AT3).

import os
import requests
from flask import Flask, render_template, Response

app = Flask(__name__)

# La liste de mes services : un nom affiché, et l'adresse interne à tester.
# "adresse" utilise le nom du conteneur (Docker résout le nom tout seul sur le réseau).
# "icone" et "description" servent seulement à l'affichage de la page d'accueil.
SERVICES = [
    {"nom": "Films & séries", "cle": "jellyfin", "url": "http://jellyfin:8096", "lien": "jellyfin",
     "icone": "🎬", "description": "Jellyfin · mes films et séries en streaming"},
    {"nom": "Mots de passe", "cle": "vaultwarden", "url": "http://vaultwarden:80", "lien": "vault",
     "icone": "🔐", "description": "Vaultwarden · coffre-fort de mots de passe"},
    {"nom": "Fichiers", "cle": "nextcloud", "url": "http://nextcloud:80/status.php", "lien": "fichiers",
     "icone": "📁", "description": "Nextcloud · mon cloud personnel"},
    {"nom": "Graphiques", "cle": "grafana", "url": "http://grafana:3000/api/health", "lien": "grafana",
     "icone": "📊", "description": "Grafana · tableaux de bord de supervision"},
    {"nom": "Supervision", "cle": "prometheus", "url": "http://prometheus:9090/-/healthy", "lien": "prometheus",
     "icone": "📡", "description": "Prometheus · mesures et alertes"},
]

# Le nom de domaine de base, lu dans l'environnement (voir le fichier .env).
DOMAINE = os.environ.get("DOMAINE", "homelab.lan")


def est_en_ligne(url):
    # On essaie de joindre le service. S'il répond (même une erreur HTTP), il est "en ligne".
    # S'il ne répond pas du tout en 2 secondes, il est "en panne".
    try:
        requests.get(url, timeout=2)
        return True
    except requests.RequestException:
        return False


def etat_des_services():
    # On regarde chaque service une fois et on renvoie la liste avec son état.
    resultat = []
    for s in SERVICES:
        service = dict(s)
        service["en_ligne"] = est_en_ligne(s["url"])
        resultat.append(service)
    return resultat


@app.route("/")
def accueil():
    # La page d'accueil : on passe la liste des services au gabarit HTML.
    return render_template("index.html", services=etat_des_services(), domaine=DOMAINE)


@app.route("/health")
def health():
    # Un simple "ok" : si cette route répond, c'est que l'appli tourne.
    return {"status": "ok"}


@app.route("/metrics")
def metrics():
    # On écrit à la main le format texte de Prometheus (pour bien comprendre ce que c'est).
    # Chaque ligne = une mesure : homelab_service_up{service="jellyfin"} 1
    lignes = [
        "# HELP homelab_service_up 1 si le service repond, 0 sinon",
        "# TYPE homelab_service_up gauge",
    ]
    for s in etat_des_services():
        valeur = 1 if s["en_ligne"] else 0
        lignes.append(f'homelab_service_up{{service="{s["cle"]}"}} {valeur}')
    # Prometheus veut ce type de contenu précis.
    return Response("\n".join(lignes) + "\n", mimetype="text/plain")


if __name__ == "__main__":
    # host="0.0.0.0" : l'appli est joignable depuis l'extérieur du conteneur (obligatoire en Docker).
    app.run(host="0.0.0.0", port=5000)
