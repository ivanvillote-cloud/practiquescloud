###############################################################################
# Pt 1.4 - Exercici 2 (Part C): VPC, subxarxes i 6 EC2 amb Terraform
# Modul OPT: Cloud Computing - ASIX2 - INS Provencana
#
# VPC      : 10.0.0.0/16
# Subnet A : 10.0.32.0/25  (us-east-1a) -> ex2-a1, ex2-a2
# Subnet B : 10.0.30.0/23  (us-east-1a) -> ex2-b1, ex2-b2
# Subnet C : 10.0.33.0/28  (us-east-1a) -> ex2-c1, ex2-c2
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
  description = "Regio AWS"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "Bloc CIDR de la VPC principal"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone" {
  description = "Zona d'alta disponibilitat on es creen les 3 subxarxes"
  type        = string
  default     = "us-east-1a"
}

variable "subnets" {
  description = "Subxarxes a crear dins de la VPC"
  type = map(string)
  default = {
    A = "10.0.32.0/25"
    B = "10.0.30.0/23"
    C = "10.0.33.0/28"
  }
}

variable "instance_type" {
  description = "Tipus d'instancia EC2"
  type        = string
  default     = "t3.micro"
}

variable "instances_per_subnet" {
  description = "Instancies a desplegar a cada subxarxa"
  type        = number
  default     = 2
}

variable "key_name" {
  description = "Parell de claus precreat al Learner Lab"
  type        = string
  default     = "vockey"
}

provider "aws" {
  region = var.region
}

# VPC principal
resource "aws_vpc" "pt14" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "pt1-4-ex2-vpc"
  }
}

# 3 subxarxes a la mateixa AZ
resource "aws_subnet" "subnet" {
  for_each                = var.subnets
  vpc_id                  = aws_vpc.pt14.id
  cidr_block              = each.value
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name = "Subnet ${each.key}"
  }
}

# Internet Gateway i taula de rutes publica
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.pt14.id

  tags = {
    Name = "pt1-4-ex2-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.pt14.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "pt1-4-ex2-rt"
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.subnet
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# AMI oficial Amazon Linux 2023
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
}

# 2 instancies per subxarxa = 6 instancies en total
resource "aws_instance" "ec2" {
  for_each = {
    for pair in setproduct(keys(var.subnets), range(var.instances_per_subnet)) :
    "${pair[0]}${pair[1] + 1}" => pair[0]
  }

  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.subnet[each.value].id
  vpc_security_group_ids = [aws_vpc.pt14.default_security_group_id]
  key_name               = var.key_name

  tags = {
    Name = "ex2-${lower(each.key)}"
  }
}

output "vpc_id" {
  description = "ID de la VPC creada"
  value       = aws_vpc.pt14.id
}

output "subnets" {
  description = "ID i CIDR de les 3 subxarxes"
  value = {
    for k, s in aws_subnet.subnet : k => {
      id        = s.id
      cidr_block = s.cidr_block
      az        = s.availability_zone
    }
  }
}

output "ec2_instances" {
  description = "Nom, ID, subxarxa i IP publica de les 6 instancies"
  value = {
    for k, i in aws_instance.ec2 : k => {
      name      = i.tags["Name"]
      id        = i.id
      subnet_id = i.subnet_id
      public_ip = i.public_ip
      state     = i.instance_state
    }
  }
}
