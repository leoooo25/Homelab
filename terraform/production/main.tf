# main.tf (production) — mon serveur de PRODUCTION dans le cloud Hetzner, créé par Terraform
#
# Ma tour = la PRÉPRODUCTION (je teste dessus). Ce serveur = la PRODUCTION (accessible à tous).
# Les deux font tourner le MÊME compose.yaml : seul le fichier .env change.
#
# Terraform crée ici 3 choses chez Hetzner :
#   1. ma clé SSH publique (pour me connecter SANS mot de passe)
#   2. un pare-feu (seuls les ports 22, 80 et 443 sont ouverts)
#   3. le serveur, qui se configure tout seul au 1er démarrage (fichier cloud-init.yaml)
#
# Utilisation :
#   read -s TF_VAR_jeton_hetzner && export TF_VAR_jeton_hetzner
#                       (je colle mon jeton : il ne s'affiche pas et ne reste pas dans l'historique)
#   terraform init      (une fois)
#   terraform plan      (je relis ce qui va être créé)
#   terraform apply     (je crée : la facturation à l'heure commence)
#   terraform destroy   (je supprime tout : la facturation s'arrête)

terraform {
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.47"
    }
  }
}

# Le jeton d'API Hetzner : "sensitive" = Terraform ne l'affiche jamais à l'écran.
variable "jeton_hetzner" {
  description = "Jeton d'API Hetzner Cloud"
  type        = string
  sensitive   = true
}

# Le modèle de serveur. En variable : si un modèle est en rupture, je change juste cette valeur.
variable "type_serveur" {
  description = "Modèle de serveur Hetzner"
  type        = string
  default     = "cx23" # 2 processeurs, 4 Go de RAM, 40 Go de disque
}

provider "hcloud" {
  token = var.jeton_hetzner
}

# 1. Ma clé SSH publique, envoyée chez Hetzner.
#    (Les clés PUBLIQUES sont dans le dossier cles/ : elles ne sont pas secrètes.
#     Les clés PRIVÉES restent dans ~/.ssh sur ma tour, et dans un secret GitHub pour la CI.)
resource "hcloud_ssh_key" "leo" {
  name       = "cle-leo"
  public_key = file("${path.module}/cles/leo.pub")
}

# 2. Le pare-feu du fournisseur : tout est fermé, sauf SSH (22) et le web (80/443).
resource "hcloud_firewall" "homelab" {
  name = "homelab-pare-feu"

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

# 3. Le serveur.
resource "hcloud_server" "homelab" {
  name         = "homelab-prod"
  image        = "ubuntu-24.04"
  server_type  = var.type_serveur
  location     = "nbg1" # Nuremberg (Allemagne) : données en Europe (RGPD)
  ssh_keys     = [hcloud_ssh_key.leo.id]
  firewall_ids = [hcloud_firewall.homelab.id]

  # cloud-init : le script lancé UNE fois au 1er démarrage (durcissement + Docker).
  # On lui passe 2 clés SSH publiques : la mienne, et celle de la CI (pour déployer).
  user_data = templatefile("${path.module}/cloud-init.yaml", {
    cle_ssh         = trimspace(file("${path.module}/cles/leo.pub"))         # ma clé, pour moi
    cle_deploiement = trimspace(file("${path.module}/cles/deploiement.pub")) # la clé de la CI GitHub
  })
}

# Ce qui s'affiche à la fin du "terraform apply".
output "adresse_ip" {
  description = "L'adresse IP publique de mon serveur de production"
  value       = hcloud_server.homelab.ipv4_address
}

output "connexion_ssh" {
  description = "La commande pour me connecter au serveur"
  value       = "ssh leo@${hcloud_server.homelab.ipv4_address}"
}
