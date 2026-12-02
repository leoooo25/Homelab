# Dockerfile — la recette pour mettre mon appli "accueil" dans un conteneur
#
# On part d'un petit Python, on installe les dépendances, on copie le code,
# et on lance l'appli avec gunicorn (un serveur fait pour la production,
# plus solide que le serveur de développement de Flask).

FROM python:3.12-slim

# Le dossier de travail dans le conteneur.
WORKDIR /app

# On copie d'abord les dépendances : tant qu'elles ne changent pas, Docker
# réutilise cette étape en cache (le build est plus rapide).
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Puis on copie le reste du code (accueil.py, le dossier templates).
COPY . .

# L'appli écoute sur le port 5000.
EXPOSE 5000

# Vérifie toute seule que l'appli répond ; sinon Docker la marque "unhealthy".
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD python -c "import requests; requests.get('http://localhost:5000/health', timeout=2)"

# Au démarrage : gunicorn lance l'appli. "accueil:app" = le fichier accueil.py, variable app.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "accueil:app"]
