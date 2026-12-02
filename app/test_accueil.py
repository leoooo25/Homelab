# test_accueil.py — les tests automatiques de mon appli
#
# Ils vérifient que mon appli répond bien, SANS lancer de vrai serveur.
# C'est la CI (GitHub Actions) qui les lance à chaque modification : si un test
# échoue, l'image n'est pas publiée. C'est ça, "déployer en continu" sans casser.
#
# Pour les lancer à la main :  cd app && pytest -v

from accueil import app


def test_health():
    # /health doit répondre 200 et dire "ok".
    client = app.test_client()
    reponse = client.get("/health")
    assert reponse.status_code == 200
    assert reponse.get_json() == {"status": "ok"}


def test_metrics_format_prometheus():
    # /metrics doit renvoyer du texte au format Prometheus, avec une ligne par service.
    client = app.test_client()
    reponse = client.get("/metrics")
    assert reponse.status_code == 200
    texte = reponse.get_data(as_text=True)
    assert "homelab_service_up" in texte
    assert 'service="jellyfin"' in texte


def test_page_accueil_s_affiche():
    # La page d'accueil doit s'afficher (code 200) et contenir le titre.
    client = app.test_client()
    reponse = client.get("/")
    assert reponse.status_code == 200
    assert "Mon homelab" in reponse.get_data(as_text=True)
