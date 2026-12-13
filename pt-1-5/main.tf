# =============================================================================
# main.tf - Recursos principals de la infraestructura
# Pràctica 1.5 (RA1) - Cloud Computing - INS Provençana
#
# Conté: VPC, subxarxes públiques i privades, Internet Gateway, taula de rutes,
# Security Group, instàncies EC2 i bucket S3 condicional.
# =============================================================================

# -----------------------------------------------------------------------------
# Tags comuns a tots els recursos (requisit: tags amb el nom del projecte)
# -----------------------------------------------------------------------------
locals {
  common_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

# Zones de disponibilitat de la regió on es reparteixen les subxarxes.
data "aws_availability_zones" "available" {
  state = "available"
}

# Compte d'AWS actual: s'usa per fer únic el nom del bucket S3.
data "aws_caller_identity" "current" {}

# AMI per defecte: última Amazon Linux 2023 x86_64.
# Només s'utilitza si la variable instance_ami es deixa buida.
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# =============================================================================
# PAS 2: Xarxa i subxarxes
# =============================================================================

# VPC principal amb el CIDR indicat a la variable vpc_cidr.
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-vpc"
  })
}

# Subxarxes públiques: subnet_count subxarxes amb count.
# Els CIDR es calculen amb cidrsubnet (10.0.0.0/24, 10.0.1.0/24, ...).
resource "aws_subnet" "public" {
  count = var.subnet_count

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = data.aws_availability_zones.available.names[count.index % length(data.aws_availability_zones.available.names)]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-public-subnet-${count.index + 1}"
    Type = "public"
  })
}

# Subxarxes privades: subnet_count subxarxes, amb CIDR a continuació de les públiques
# per evitar solapaments (10.0.2.0/24, 10.0.3.0/24, ...).
resource "aws_subnet" "private" {
  count = var.subnet_count

  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + var.subnet_count)
  availability_zone = data.aws_availability_zones.available.names[(count.index + var.subnet_count) % length(data.aws_availability_zones.available.names)]

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-private-subnet-${count.index + 1}"
    Type = "private"
  })
}

# Internet Gateway associat a la VPC.
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-igw"
  })
}

# Taula de rutes per a les subxarxes públiques.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-public-rt"
  })
}

# Ruta per defecte (0.0.0.0/0) cap a l'Internet Gateway.
resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

# Associació de la taula de rutes pública a cada subxarxa pública.
resource "aws_route_table_association" "public" {
  count = var.subnet_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id

  depends_on = [aws_route.public_internet]
}

# =============================================================================
# PAS 3: Security Group i instàncies EC2
# =============================================================================

# Security Group amb les 4 regles demanades.
resource "aws_security_group" "web" {
  name        = "${var.project_name}-sg"
  description = "HTTP obert, SSH limitat a my_ip, ICMP nomes des de la VPC i egress total"
  vpc_id      = aws_vpc.main.id

  # Regla 1: HTTP (port 80) des de qualsevol IP.
  ingress {
    description = "HTTP des de qualsevol IP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Regla 2: SSH (port 22) només des de la xarxa indicada a my_ip.
  ingress {
    description = "SSH nomes des de my_ip"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  # Regla 3: ICMP (ping) només des de l'interior de la VPC.
  ingress {
    description = "ICMP nomes des de la VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Regla 4: egress, tot el tràfic cap a qualsevol IP.
  egress {
    description = "Tot el traffic de sortida"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-sg"
  })
}

# Instàncies públiques: subnet_count * instance_count instàncies repartides
# entre les subxarxes públiques (count.index % subnet_count) i amb IP pública.
resource "aws_instance" "public" {
  count = var.subnet_count * var.instance_count

  ami                         = var.instance_ami != "" ? var.instance_ami : data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[count.index % var.subnet_count].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true

  # Servidor web senzill per comprovar que la regla HTTP funciona.
  user_data = <<-EOF
    #!/bin/bash
    dnf install -y httpd
    systemctl enable --now httpd
    echo "<h1>${var.project_name} - instancia publica ${count.index + 1}</h1>" > /var/www/html/index.html
  EOF

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-public-instance-${count.index + 1}"
    Type = "public"
  })

  # Les instàncies públiques necessiten la taula de rutes ja associada (sortida a Internet).
  depends_on = [aws_route_table_association.public]
}

# Instàncies privades: mateixa distribució per subxarxes privades i SENSE IP pública.
resource "aws_instance" "private" {
  count = var.subnet_count * var.instance_count

  ami                         = var.instance_ami != "" ? var.instance_ami : data.aws_ami.amazon_linux.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private[count.index % var.subnet_count].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = false

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-private-instance-${count.index + 1}"
    Type = "private"
  })

  depends_on = [aws_security_group.web]
}

# =============================================================================
# PAS 4: Bucket S3 condicional
# =============================================================================

# El bucket S3 només es crea si create_s3_bucket és true (count 0 o 1).
resource "aws_s3_bucket" "this" {
  count = var.create_s3_bucket ? 1 : 0

  # Nom en minúscules, amb project_name i l'ID del compte per garantir que és únic.
  # La regió del bucket és la del proveïdor (var.region).
  bucket = lower("${var.project_name}-${data.aws_caller_identity.current.account_id}-bucket")

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-bucket"
  })
}

# Bloqueja l'accés públic al bucket (bona pràctica de seguretat).
resource "aws_s3_bucket_public_access_block" "this" {
  count = var.create_s3_bucket ? 1 : 0

  bucket                  = aws_s3_bucket.this[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
