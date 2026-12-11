# main.tf — mon infrastructure décrite en code (Terraform)
#
# Au lieu de créer les choses à la main, je les DÉCRIS ici, et Terraform les crée :
#   terraform init     (télécharge le provider, une seule fois)
#   terraform plan     (montre ce qui va être créé)
#   terraform apply    (crée l'infra)
#   terraform destroy  (supprime tout)
#
# Ici, Terraform crée le RÉSEAU sur lequel tous mes conteneurs vont se parler.
# C'est le lien entre mon infra (ce fichier) et mes applications (compose.yaml, qui
# utilise ce réseau en "external"). C'est l'esprit de l'AT1 : automatiser l'infra.
# Pour le serveur de production dans le cloud, voir le dossier production/.

terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

# Le réseau de ma plateforme. compose.yaml le réutilise (networks: homelab, external: true).
resource "docker_network" "homelab" {
  name = var.nom_reseau
}
