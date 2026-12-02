# outputs.tf — les infos affichées à la fin d'un "terraform apply"
#
# Pratique pour vérifier d'un coup d'œil ce qui a été créé.

output "reseau_cree" {
  description = "Le nom du réseau que Terraform a créé"
  value       = docker_network.homelab.name
}
