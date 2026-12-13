# =============================================================================
# provider.tf - Configuració del proveïdor AWS
# Pràctica 1.5 (RA1) - Cloud Computing - INS Provençana
# =============================================================================

terraform {
  # Versió mínima de Terraform requerida.
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Proveïdor AWS: la regió ve de la variable region (mai hardcodejada).
provider "aws" {
  region = var.region
}
