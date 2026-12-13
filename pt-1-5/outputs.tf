# =============================================================================
# outputs.tf - Valors de sortida
# Pràctica 1.5 (RA1) - Cloud Computing - INS Provençana
# =============================================================================

# --- Instàncies públiques -----------------------------------------------------
output "public_instance_ids" {
  description = "IDs de les instàncies públiques."
  value       = [for i in aws_instance.public : i.id]
}

output "public_instance_public_ips" {
  description = "IPs públiques de les instàncies públiques."
  value       = [for i in aws_instance.public : i.public_ip]
}

output "public_instance_private_ips" {
  description = "IPs privades de les instàncies públiques."
  value       = [for i in aws_instance.public : i.private_ip]
}

# --- Instàncies privades ------------------------------------------------------
output "private_instance_ids" {
  description = "IDs de les instàncies privades."
  value       = [for i in aws_instance.private : i.id]
}

output "private_instance_private_ips" {
  description = "IPs privades de les instàncies privades."
  value       = [for i in aws_instance.private : i.private_ip]
}

# --- Bucket S3 ----------------------------------------------------------------
# Protegit: si create_s3_bucket és false no s'accedeix a this[0] i retorna null.
output "s3_bucket_name" {
  description = "Nom del bucket S3 creat (null si create_s3_bucket és false)."
  value       = var.create_s3_bucket ? aws_s3_bucket.this[0].bucket : null
}

# --- Xarxa (extra) ------------------------------------------------------------
output "vpc_id" {
  description = "ID de la VPC creada."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs de les subxarxes públiques."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs de les subxarxes privades."
  value       = aws_subnet.private[*].id
}
