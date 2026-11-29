###############################################################################
# Pt 1.4 - Exercici 1: Primeres instancies EC2 amb Terraform
# Modul OPT: Cloud Computing - ASIX2 - INS Provencana
#
# 2 instancies EC2 t3.micro amb Amazon Linux 2023 a la regio us-east-1.
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

#variables
variable "region" {
  description = "Regio AWS on es despleguen les instancies"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Tipus d'instancia EC2"
  type        = string
  default     = "t3.micro"
}

variable "instance_count" {
  description = "Nombre d'instancies EC2 a crear"
  type        = number
  default     = 2
}

variable "key_name" {
  description = "Parell de claus del laboratori (precreat al Learner Lab)"
  type        = string
  default     = "vockey"
}

provider "aws" {
  region = var.region
}

# AMI oficial d'Amazon Linux 2023 (la mes recent disponible)
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# 2 instancies EC2 amb un sol recurs i un bucle count
resource "aws_instance" "ec2" {
  count         = var.instance_count
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type
  key_name      = var.key_name

  tags = {
    Name = "pt1-4-ex1-ec2-${count.index + 1}"
  }
}

output "instance_ids" {
  description = "IDs de les 2 instancies creades"
  value       = aws_instance.ec2[*].id
}

output "public_ips" {
  description = "IPs publiques de les instancies"
  value       = aws_instance.ec2[*].public_ip
}

output "private_ips" {
  description = "IPs privades de les instancies"
  value       = aws_instance.ec2[*].private_ip
}
