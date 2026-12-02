# main.tf (exemple cloud) — créer un VRAI serveur dans le cloud avec Terraform
#
# Ce fichier montre comment je déploierais mon homelab sur un serveur en ligne,
# chez Hetzner (un hébergeur à ~4 €/mois). C'est l'exemple "cloud" de mon AT1 :
# même principe qu'en local, mais au lieu d'un réseau Docker, Terraform crée une
# VRAIE machine, son pare-feu, et l'installe toute seule au premier démarrage.
#
# Pour l'utiliser en vrai (optionnel) :
#   1. créer un compte Hetzner Cloud, générer un jeton API
#   2. export TF_VAR_jeton_hetzner="mon-jeton"
#   3. terraform init && terraform apply
# Je ne l'applique pas pour l'examen : je l'explique. Mais il est complet et correct.

terraform {
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.47"
    }
  }
}

variable "jeton_hetzner" {
  description = "Jeton d'API Hetzner Cloud"
  type        = string
  sensitive   = true # Terraform ne l'affichera jamais
}

provider "hcloud" {
  token = var.jeton_hetzner
}

# Le pare-feu : on n'ouvre QUE le web (80/443) et SSH (22). Tout le reste est fermé.
resource "hcloud_firewall" "homelab" {
  name = "homelab-firewall"

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "22"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "80"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "443"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
}

# Le serveur. "user_data" = un script lancé UNE fois au tout premier démarrage :
# il installe Docker automatiquement. C'est "cloud-init".
resource "hcloud_server" "homelab" {
  name         = "homelab"
  image        = "ubuntu-24.04"
  server_type  = "cx22" # 2 vCPU, 4 Go de RAM : assez pour le homelab
  location     = "nbg1"
  firewall_ids = [hcloud_firewall.homelab.id]

  user_data = <<-EOT
    #cloud-config
    package_update: true
    runcmd:
      - curl -fsSL https://get.docker.com | sh
      - systemctl enable --now docker
  EOT
}

output "adresse_ip" {
  description = "L'adresse IP publique de mon serveur"
  value       = hcloud_server.homelab.ipv4_address
}
