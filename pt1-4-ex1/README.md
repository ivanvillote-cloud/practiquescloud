# Pt 1.4 — Exercici 1: Primeres instàncies EC2 amb Terraform

**Mòdul:** OPT — Cloud Computing · **Curs:** 2026-2027 · **Grup:** ASIX2
**Alumne:** Ivan Villote · **Data:** 29/11/2026

---

## 1. Objectiu

Iniciar-se en la Infraestructura com a Codi (IaC) creant **2 instàncies EC2** amb Terraform a la regió **us-east-1**:

| Paràmetre | Valor |
|---|---|
| Tipus d'instància | `t3.micro` |
| Sistema operatiu | Amazon Linux 2023 (`al2023-ami-2023.*-x86_64`) |
| Regió | `us-east-1` (N. Virginia) |
| Parell de claus | `vockey` (precreat al Learner Lab) |
| Quantitat | 2 (recurs `aws_instance` amb `count = 2`) |

Topologia dissenyada amb **draw.io** (font editable `assets/topologia.drawio`) i exportada en PNG:

![Topologia](assets/topologia.png)

---

## 2. Estructura del repositori

```
practiquescloud/
└── pt1-4-ex1/
    ├── assets/
    │   ├── topologia.png
    │   ├── topologia.drawio
    │   └── 01-ec2-instances.jpg
    ├── .gitignore
    ├── main.tf
    └── README.md
```

---

## 3. Procediment pas a pas

1. **Preparar l'entorn**: `terraform init` descarrega el provider `hashicorp/aws` (~> 6.0) i crea `.terraform.lock.hcl`.
2. **Definir variables** (`region`, `instance_type`, `instance_count`, `key_name`) dins de `main.tf`.
3. **Consultar l'AMI** oficial més recent d'Amazon Linux 2023 mitjançant un *data source* (`most_recent = true`, `owners = ["amazon"]`). No s'hardcodeja cap ID d'AMI.
4. **Crear les 2 instàncies** amb un sol recurs i `count = 2`; les etiquetes són `pt1-4-ex1-ec2-1` i `pt1-4-ex1-ec2-2`.
5. **Validar i aplicar**: `terraform validate`, `terraform plan`, `terraform apply -auto-approve`.
6. **Verificar al panell d'AWS**: consola EC2 → *Instances*, filtre `pt1-4-ex1`.

### Captura real de la consola AWS

![Instàncies EC2](assets/01-ec2-instances.jpg)

---

## 4. Codi Terraform (`main.tf`)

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

resource "aws_instance" "ec2" {
  count         = 2
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = "t3.micro"
  key_name      = "vockey"

  tags = {
    Name = "pt1-4-ex1-ec2-${count.index + 1}"
  }
}
```

---

## 5. Execució

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply -auto-approve
```

### Sortida real del `terraform apply`

```text
data.aws_ami.amazon_linux_2023: Read complete after 1s [id=ami-000d209a4fc9822c4]
aws_instance.ec2[1]: Creation complete after 14s [id=i-0e601bfb57bb290e8]
aws_instance.ec2[0]: Creation complete after 14s [id=i-0e495215f58b9887c]

Apply complete! Resources: 2 added, 0 changed, 0 destroyed.

instance_ids = ["i-0e495215f58b9887c", "i-0e601bfb57bb290e8"]
private_ips  = ["172.31.19.243", "172.31.18.37"]
public_ips   = ["98.84.113.131", "35.172.180.195"]
```

| Nom | ID | Tipus | Estat | IP pública | AZ |
|---|---|---|---|---|---|
| pt1-4-ex1-ec2-1 | `i-0e495215f58b9887c` | t3.micro | Running | 98.84.113.131 | us-east-1 (default VPC) |
| pt1-4-ex1-ec2-2 | `i-0e601bfb57bb290e8` | t3.micro | Running | 35.172.180.195 | us-east-1 (default VPC) |

---

## 6. Neteja

El laboratori (AWS Academy Learner Lab) només permet **9 instàncies actives simultànies** i elimina automàticament l'excés. Per aquest motiu, després de verificar-les amb la captura anterior, les instàncies es van eliminar amb:

```bash
terraform destroy -auto-approve
```

```text
Destroy complete! Resources: 2 destroyed.
```

---

## 7. Conclusions

- S'han creat **2 instàncies t3.micro amb Amazon Linux 2023** a `us-east-1` de forma declarativa amb Terraform.
- L'ús d'un *data source* per a l'AMI fa que el codi sigui reutilitzable i no depengui d'un ID fix.
- El bucle `count` permet escalar el nombre d'instàncies canviant una sola variable.
- La topologia s'ha documentat amb draw.io i s'ha verificat el resultat a la consola d'AWS amb una captura real.
