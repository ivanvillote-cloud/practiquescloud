###############################################################################
# Pt 2.2 - Infraestructura bàsica a AWS amb Terraform
# Mòdul OPT: Cloud Computing - ASIX2 - INS Provençana
#
# Arquitectura:
#   VPC-03 (10.0.0.0/16)
#     ├── Public Subnet A (10.0.1.0/24) us-east-1a -> ec2-a
#     └── Public Subnet B (10.0.2.0/24) us-east-1b -> ec2-b
#   Internet Gateway + taula de rutes pública (0.0.0.0/0 -> IGW)
#   Security Group: SSH 0.0.0.0/0, ICMP 10.0.0.0/16, egress tot permès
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

provider "aws" {
  region = "us-east-1"
}

###############################################################################
# VPC
###############################################################################

resource "aws_vpc" "vpc03" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "VPC-03"
  }
}

###############################################################################
# Subxarxes públiques
###############################################################################

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.vpc03.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "Public Subnet A"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.vpc03.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "Public Subnet B"
  }
}

###############################################################################
# Internet Gateway
###############################################################################

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc03.id

  tags = {
    Name = "VPC-03-IGW"
  }
}

###############################################################################
# Taula de rutes pública
###############################################################################

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc03.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "Public Route Table"
  }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

###############################################################################
# Security Group
###############################################################################

resource "aws_security_group" "pt22" {
  name        = "pt2-2-sg"
  description = "SSH des de qualsevol lloc, ICMP nomes des de la VPC i egress total"
  vpc_id      = aws_vpc.vpc03.id

  # SSH des de qualsevol origen
  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ICMP només des de dins de la VPC
  ingress {
    description = "ICMP from VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  # Tot el transit de sortida permes
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "pt2-2-sg"
  }
}

###############################################################################
# AMI Amazon Linux (la mes recent)
###############################################################################

data "aws_ami" "amazon_linux" {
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

###############################################################################
# Instancies EC2
###############################################################################

resource "aws_instance" "ec2_a" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.pt22.id]
  key_name               = "vockey"

  tags = {
    Name = "ec2-a"
  }
}

resource "aws_instance" "ec2_b" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_b.id
  vpc_security_group_ids = [aws_security_group.pt22.id]
  key_name               = "vockey"

  tags = {
    Name = "ec2-b"
  }
}
