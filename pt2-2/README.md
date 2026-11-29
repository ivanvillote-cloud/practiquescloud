# Pt 2.2 — Infraestructura bàsica a AWS amb Terraform

**Mòdul:** OPT — Cloud Computing
**Curs:** 2026-2027 · **Grup:** ASIX2
**Alumne:** Ivan Villote
**Pràctica:** Pt2.2 (RA1 / RA2)
**Data:** 29/11/2026

---

## 1. Objectiu

Desplegar amb **Terraform** una infraestructura bàsica a AWS a la regió **us-east-1** formada per:

- Una VPC anomenada **VPC-03** amb el bloc `10.0.0.0/16`.
- Dues **subxarxes públiques** en zones d'alta disponibilitat diferents:
  - **Public Subnet A** → `10.0.1.0/24` a `us-east-1a`
  - **Public Subnet B** → `10.0.2.0/24` a `us-east-1b`
  - Totes dues amb **auto-assign public IPv4** activat.
- Un **Internet Gateway** associat a la VPC.
- Una **taula de rutes pública** amb ruta per defecte `0.0.0.0/0` cap a l'IGW, associada a les dues subxarxes.
- Un **Security Group** amb:
  - SSH (22/tcp) des de qualsevol origen (`0.0.0.0/0`).
  - ICMP només des de dins de la VPC (`10.0.0.0/16`).
  - Tot el trànsit de sortida permès (`0.0.0.0/0`).
- Dues **instàncies EC2 t3.micro** amb Amazon Linux, una a cada subxarxa, amb el parell de claus **vockey**, el Security Group creat i les etiquetes `ec2-a` i `ec2-b`.

![Arquitectura](assets/00-arquitectura.png)

---

## 2. Estructura del repositori

```
practiquescloud/
└── pt2-2/
    ├── assets/
    │   ├── 00-arquitectura.png
    │   ├── 01-vpc-03.jpg
    │   ├── 02-subnet-a.jpg
    │   ├── 03-subnet-b.jpg
    │   ├── 04-internet-gateway.jpg
    │   ├── 05-route-table.jpg
    │   ├── 06-security-group-inbound.jpg
    │   ├── 07-security-group-outbound.jpg
    │   ├── 08-ec2-instances.jpg
    │   ├── 09-ec2-a-detalle.jpg
    │   └── 10-ec2-a-security.jpg
    ├── .gitignore
    ├── main.tf
    ├── outputs.tf
    └── README.md
```

---

## 3. Requisits previs

- **Terraform** ≥ 1.5 (provat amb 1.17.2)
- **AWS CLI** v2 configurada amb credencials vàlides de la compte (AWS Academy Learner Lab)
- El parell de claus **`vockey`** ha d'existir a la regió `us-east-1` (ve precreat a l'entorn del lab)

---

## 4. Codi Terraform

### `main.tf`

```hcl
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

# VPC-03
resource "aws_vpc" "vpc03" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "VPC-03"
  }
}

# Public Subnet A
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.vpc03.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "Public Subnet A"
  }
}

# Public Subnet B
resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.vpc03.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "Public Subnet B"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc03.id

  tags = {
    Name = "VPC-03-IGW"
  }
}

# Taula de rutes pública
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

# Security Group
resource "aws_security_group" "pt22" {
  name        = "pt2-2-sg"
  description = "SSH des de qualsevol lloc, ICMP nomes des de la VPC i egress total"
  vpc_id      = aws_vpc.vpc03.id

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "ICMP from VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = ["10.0.0.0/16"]
  }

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

# AMI Amazon Linux 2023 més recent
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

# Instància ec2-a (Public Subnet A)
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

# Instància ec2-b (Public Subnet B)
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
```

### `outputs.tf`

```hcl
output "vpc_id" {
  description = "ID de la VPC-03"
  value       = aws_vpc.vpc03.id
}

output "subnet_a_id" {
  description = "ID de la Public Subnet A"
  value       = aws_subnet.public_a.id
}

output "subnet_b_id" {
  description = "ID de la Public Subnet B"
  value       = aws_subnet.public_b.id
}

output "ec2_a_public_ip" {
  description = "IP publica de la instancia ec2-a"
  value       = aws_instance.ec2_a.public_ip
}

output "ec2_b_public_ip" {
  description = "IP publica de la instancia ec2-b"
  value       = aws_instance.ec2_b.public_ip
}
```

---

## 5. Desplegament

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply -auto-approve
```

### Sortida del `terraform apply`

```text
aws_vpc.vpc03: Creating...
aws_vpc.vpc03: Creation complete after 3s [id=vpc-087abf1459be22650]
aws_internet_gateway.igw: Creating...
aws_subnet.public_a: Creating...
aws_subnet.public_b: Creating...
aws_security_group.pt22: Creating...
aws_internet_gateway.igw: Creation complete after 1s [id=igw-00a0dbddc0ccf3194]
aws_route_table.public: Creating...
aws_route_table.public: Creation complete after 2s [id=rtb-0fbf0a4a9a02a74b1]
aws_security_group.pt22: Creation complete after 4s [id=sg-064e006f48b8dc97f]
aws_subnet.public_b: Creation complete after 12s [id=subnet-0f7e46ab6306923c3]
aws_subnet.public_a: Creation complete after 12s [id=subnet-067ee8ab9db0471e5]
aws_route_table_association.public_b: Creating...
aws_route_table_association.public_a: Creating...
aws_instance.ec2_b: Creating...
aws_instance.ec2_a: Creating...
aws_route_table_association.public_b: Creation complete after 1s
aws_route_table_association.public_a: Creation complete after 1s
aws_instance.ec2_b: Creation complete after 14s [id=i-0fc49a02aa6542895]
aws_instance.ec2_a: Creation complete after 14s [id=i-03b364c7d21de06a1]

Apply complete! Resources: 10 added, 0 changed, 0 destroyed.

Outputs:

ec2_a_public_ip = "100.55.84.113"
ec2_b_public_ip = "44.206.251.168"
subnet_a_id     = "subnet-067ee8ab9db0471e5"
subnet_b_id     = "subnet-0f7e46ab6306923c3"
vpc_id          = "vpc-087abf1459be22650"
```

---

## 6. Verificació

### 6.1 VPC-03

`aws ec2 describe-vpcs --filters "Name=tag:Name,Values=VPC-03"`

![VPC-03](assets/01-vpc-03.jpg)

VPC `vpc-087abf1459be22650`, CIDR `10.0.0.0/16`, estat *Available*, DNS hostnames i resolució habilitats.

### 6.2 Public Subnet A

![Public Subnet A](assets/02-subnet-a.jpg)

`subnet-067ee8ab9db0471e5` · `10.0.1.0/24` · `us-east-1a` · **Auto-assign public IPv4: Yes**

### 6.3 Public Subnet B

![Public Subnet B](assets/03-subnet-b.jpg)

`subnet-0f7e46ab6306923c3` · `10.0.2.0/24` · `us-east-1b` · **Auto-assign public IPv4: Yes**

### 6.4 Internet Gateway

![Internet Gateway](assets/04-internet-gateway.jpg)

`igw-00a0dbddc0ccf3194` · estat **Attached** a `VPC-03`.

### 6.5 Taula de rutes pública

![Taula de rutes](assets/05-route-table.jpg)

`rtb-0fbf0a4a9a02a74b1` amb 2 rutes:

| Destinació | Target | Estat |
|---|---|---|
| `0.0.0.0/0` | `igw-00a0dbddc0ccf3194` | Active |
| `10.0.0.0/16` | local | Active |

**Explicit subnet associations: 2 subnets** (Public Subnet A i B).

### 6.6 Security Group — regles d'entrada

![SG inbound](assets/06-security-group-inbound.jpg)

| Tipus | Protocol | Port | Origen | Descripció |
|---|---|---|---|---|
| SSH | TCP | 22 | `0.0.0.0/0` | SSH from anywhere |
| All ICMP - IPv4 | ICMP | All | `10.0.0.0/16` | ICMP from VPC |

### 6.7 Security Group — regles de sortida

![SG outbound](assets/07-security-group-outbound.jpg)

| Tipus | Protocol | Port | Destinació |
|---|---|---|---|
| All traffic | All | All | `0.0.0.0/0` |

### 6.8 Instàncies EC2

![Instàncies EC2](assets/08-ec2-instances.jpg)

| Nom | ID | Tipus | Estat | Comprovació | AZ |
|---|---|---|---|---|---|
| ec2-a | `i-03b364c7d21de06a1` | t3.micro | Running | 3/3 passed | us-east-1a |
| ec2-b | `i-0fc49a02aa6542895` | t3.micro | Running | 3/3 passed | us-east-1b |

### 6.9 Detall d'ec2-a

![Detall ec2-a](assets/09-ec2-a-detalle.jpg)

Instància `t3.micro` a `VPC-03` / `Public Subnet A`, IP pública `100.55.84.113`, IP privada `10.0.1.252`.

### 6.10 Seguretat aplicada a ec2-a

![Seguretat ec2-a](assets/10-ec2-a-security.jpg)

Security Group `sg-064e006f48b8dc97f` (`pt2-2-sg`) associat a la instància amb les regles SSH i ICMP correctes.

### 6.11 Resum per CLI

```text
$ aws ec2 describe-instances --filters "Name=tag:Name,Values=ec2-a,ec2-b" \
    --query "Reservations[].Instances[].{Name:Tags[?Key=='Name']|[0].Value,Type:InstanceType,State:State.Name,AZ:Placement.AvailabilityZone,Subnet:SubnetId,PublicIP:PublicIpAddress,Key:KeyName}"

ec2-a | t3.micro | running | us-east-1a | subnet-067ee8ab9db0471e5 | 100.55.84.113 | vockey
ec2-b | t3.micro | running | us-east-1b | subnet-0f7e46ab6306923c3 | 44.206.251.168 | vockey
```

---

## 7. Neteja de recursos

Per evitar consumir crèdit del lab:

```bash
terraform destroy -auto-approve
```

---

## 8. Conclusions

- S'ha desplegat tota la infraestructura de forma **declarativa** amb Terraform, obtenint els **10 recursos** esperats sense errors.
- Les dues subxarxes estan en AZ diferents i tenen **assignació automàtica d'IP pública**, fet que permet que les instàncies tinguin connectivitat a Internet a través de l'IGW i la taula de rutes pública.
- El Security Group aplica **principi de mínim privilegi** a l'entrada (SSH obert per administració i ICMP només des de la VPC) i permet tota la sortida.
- L'ús de l'AMI d'Amazon Linux 2023 via `data source` fa que el codi sigui **reutilitzable** i no depengui d'un ID d'AMI fix.
