#!/usr/bin/env bash
# backup.sh — sauvegarde mes données (mots de passe, fichiers, etc.)
#
# Mes données vivent dans des "volumes" Docker. Ce script en fait une archive datée,
# et ne garde que les 7 dernières (pour ne pas remplir le disque).
#
# Le lancer à la main :   ./scripts/backup.sh
# Le lancer chaque nuit : voir le README (cron).
#
# set -euo pipefail : le script s'arrête à la première erreur au lieu de continuer en silence.
set -euo pipefail

# Où ranger les sauvegardes, et combien en garder.
DESTINATION="${1:-$HOME/homelab-backups}"
GARDER=7

# Les volumes qui contiennent des données précieuses (pas la peine de sauver les caches).
VOLUMES=(homelab_vaultwarden_data homelab_nextcloud_data homelab_nextcloud_db)

mkdir -p "$DESTINATION"
horodatage=$(date +%Y-%m-%d_%H%M%S)

for volume in "${VOLUMES[@]}"; do
  archive="$DESTINATION/${volume}-${horodatage}.tar.gz"
  # On lance un petit conteneur jetable qui voit le volume, et on archive son contenu.
  docker run --rm \
    -v "${volume}:/data:ro" \
    -v "${DESTINATION}:/backup" \
    alpine tar czf "/backup/$(basename "$archive")" -C /data .
  echo "Sauvegardé : $archive"
done

# Rotation : on supprime les archives les plus anciennes de chaque volume (on garde GARDER).
for volume in "${VOLUMES[@]}"; do
  # shellcheck disable=SC2012  # noms générés par ce script, sans espaces : ls est sûr ici
  ls -1t "$DESTINATION/${volume}"-*.tar.gz 2>/dev/null | tail -n +$((GARDER + 1)) | while read -r vieille; do
    rm -- "$vieille"
    echo "Supprimé (trop ancien) : $vieille"
  done
done

echo "Sauvegarde terminée dans $DESTINATION"
