# variables.tf — les réglages de mon infra
#
# Mettre les valeurs ici (et pas en dur dans main.tf) permet de les changer
# facilement sans toucher au reste.

variable "nom_reseau" {
  description = "Nom du réseau Docker partagé par tous les services"
  type        = string
  default     = "homelab"
}
