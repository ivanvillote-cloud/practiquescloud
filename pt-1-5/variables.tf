# =============================================================================
# variables.tf - Variables del projecte Terraform
# Pràctica 1.5 (RA1) - Cloud Computing - INS Provençana
# =============================================================================

# Regió d'AWS on es desplegaran tots els recursos.
variable "region" {
  description = "Regió d'AWS on es desplegaran els recursos."
  type        = string
  default     = "us-east-1"
}

# Nom del projecte: s'usa com a prefix als noms i als tags dels recursos.
variable "project_name" {
  description = "Nom del projecte."
  type        = string
  default     = "pt-1-5"
}

# Nombre d'instàncies EC2 que es crearan per cada subxarxa.
variable "instance_count" {
  description = "Nombre d'instàncies per subxarxa."
  type        = number
  default     = 1

  validation {
    condition     = var.instance_count > 0
    error_message = "instance_count ha de ser com a mínim 1."
  }
}

# Nombre de subxarxes de cada tipus (públiques i privades).
variable "subnet_count" {
  description = "Nombre de subxarxes per cada tipus (privades i públiques)."
  type        = number
  default     = 2

  validation {
    condition     = var.subnet_count > 0 && var.subnet_count <= 8
    error_message = "subnet_count ha d'estar entre 1 i 8."
  }
}

# Tipus d'instància EC2.
variable "instance_type" {
  description = "Tipus de la instància EC2."
  type        = string
  default     = "t3.micro"
}

# AMI (imatge) d'AWS per a les instàncies.
# Si es deixa buida, main.tf agafa l'última Amazon Linux 2023 disponible.
variable "instance_ami" {
  description = "Cadena de text que representa la imatge (AMI) d'AWS. Buida = última Amazon Linux 2023."
  type        = string
  default     = ""
}

# Interruptor per crear (o no) el bucket S3.
variable "create_s3_bucket" {
  description = "Si és true, es crea el bucket S3. Si és false, no es crea."
  type        = bool
  default     = true
}

# Xarxa de la VPC en notació CIDR (10.0.0.0/16 equival a la màscara 255.255.0.0).
variable "vpc_cidr" {
  description = "Xarxa en notació CIDR per a la VPC."
  type        = string
  default     = "10.0.0.0/16"
}

# Xarxa autoritzada a connectar-se per SSH.
# Per defecte 0.0.0.0/0 (totes les xarxes); a producció es posa la IP pròpia, p. ex. 1.2.3.4/32.
variable "my_ip" {
  description = "Xarxa en notació CIDR permesa per SSH. Per defecte, totes les xarxes."
  type        = string
  default     = "0.0.0.0/0"
}
