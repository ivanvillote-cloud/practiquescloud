# Pt 1.4 — Exercici 2: VPC, subxarxes i 6 instàncies EC2 (Consola + Terraform)

**Mòdul:** OPT — Cloud Computing · **Curs:** 2026-2027 · **Grup:** ASIX2
**Alumne:** Ivan Villote · **Data:** 29/11/2026

---

## 1. Objectiu i disseny de xarxa (Part A)

Comparar el desplegament manual amb IaC. Topologia dissenyada amb **draw.io** (font `assets/topologia.drawio`, exportada a PNG):

![Topologia](assets/topologia.png)

| Recurs | Valor |
|---|---|
| VPC principal | `10.0.0.0/16` |
| Subnet A | `10.0.32.0/25` — `us-east-1a` |
| Subnet B | `10.0.30.0/23` — `us-east-1a` |
| Subnet C | `10.0.33.0/28` — `us-east-1a` |
| Instàncies | 2 × t3.micro per subxarxa = **6** (Amazon Linux 2023, clau `vockey`) |
| Regió | `us-east-1` |

---

## 2. Estructura del repositori

```
practiquescloud/
└── pt1-4-ex2/
    ├── assets/
    │   ├── topologia.png
    │   ├── topologia.drawio
    │   ├── vpc.png
    │   ├── vpc_subnets.png
    │   ├── subnets_cidrs.png
    │   ├── ec2_instances.png
    │   └── terraform_ec2.png
    ├── .gitignore
    ├── main.tf
    └── README.md
```

---

## 3. Part B — Desplegament manual des de la consola AWS (captures reals)

1. **VPC**: *VPC → Your VPCs → Create VPC → VPC only*. Nom `pt1-4-ex2-vpc-manual`, IPv4 CIDR `10.0.0.0/16`.

   ![VPC](assets/vpc.png)

2. **Subxarxes**: *VPC → Subnets → Create subnet*, seleccionant la VPC anterior i afegint les 3 subxarxes, totes a `us-east-1a`.

   ![Subxarxes](assets/vpc_subnets.png)

   Comprovació dels CIDR exactes a la taula de la consola:

   ![CIDR subxarxes](assets/subnets_cidrs.png)

   | Subxarxa | ID | CIDR | AZ | Estat |
   |---|---|---|---|---|
   | Manual Subnet A | `subnet-0a5009aad21978cf6` | `10.0.32.0/25` | us-east-1a | Available |
   | Manual Subnet B | `subnet-089d750d936cbed94` | `10.0.30.0/23` | us-east-1a | Available |
   | Manual Subnet C | `subnet-0a9918d43024f73ea` | `10.0.33.0/28` | us-east-1a | Available |

3. **Instàncies EC2**: *EC2 → Instances → Launch instances*, 2 per subxarxa (AMI Amazon Linux 2023, `t3.micro`, clau `vockey`, IP pública automàtica).

   ![6 instàncies en execució](assets/ec2_instances.png)

   | Nom | ID | Subxarxa | Estat |
   |---|---|---|---|
   | manual-a1 | `i-0017c459c6ead0b74` | Manual Subnet A | Running |
   | manual-a2 | `i-036a3bca3c444cd02` | Manual Subnet A | Running |
   | manual-b1 | `i-0916a6e69ae2929d4` | Manual Subnet B | Running |
   | manual-b2 | `i-0554bde7d83a45a7b` | Manual Subnet B | Running |
   | manual-c1 | `i-02e8f0f97cc69680c` | Manual Subnet C | Running |
   | manual-c2 | `i-03735640b31fbfe03` | Manual Subnet C | Running |

> **Nota del laboratori:** AWS Academy Learner Lab limita el nombre d'instàncies simultànies a 9 i elimina automàticament l'excés. Per això, un cop feta la capitura, aquestes 6 instàncies manuals es van aturar/eliminar abans de desplegar la infraestructura amb Terraform.

---

## 4. Part C — Desplegament amb Terraform (IaC)

`main.tf` utilitza **variables**, `for_each` per a les 3 subxarxes i un bucle `setproduct` per generar les 6 instàncies (2 per subxarxa), a més d'un Internet Gateway i una taula de rutes pública.

```hcl
variable "subnets" {
  type = map(string)
  default = { A = "10.0.32.0/25", B = "10.0.30.0/23", C = "10.0.33.0/28" }
}

resource "aws_vpc" "pt14" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "pt1-4-ex2-vpc" }
}

resource "aws_subnet" "subnet" {
  for_each                = var.subnets
  vpc_id                  = aws_vpc.pt14.id
  cidr_block              = each.value
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
  tags = { Name = "Subnet ${each.key}" }
}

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
  tags = { Name = "ex2-${lower(each.key)}" }
}
```

### Execució

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply -auto-approve
```

### Sortida real del `terraform apply`

```text
Apply complete! Resources: 15 added, 0 changed, 0 destroyed.

vpc_id = "vpc-03b8289fcfd657e86"
subnets = {
  A = { az = "us-east-1a", cidr_block = "10.0.32.0/25", id = "subnet-0d311143652b490bd" }
  B = { az = "us-east-1a", cidr_block = "10.0.30.0/23", id = "subnet-02a103d62e646d394" }
  C = { az = "us-east-1a", cidr_block = "10.0.33.0/28", id = "subnet-0d6d53c9da21b31f5" }
}
```

| Nom | ID | IP pública | Subnet |
|---|---|---|---|
| ex2-a1 | `i-02b3aca114425098b` | 18.208.209.3 | A (`10.0.32.0/25`) |
| ex2-a2 | `i-07d0aefb3c0c4d4e1` | 3.236.38.28 | A (`10.0.32.0/25`) |
| ex2-b1 | `i-01becd00f682e5b48` | 107.23.150.36 | B (`10.0.30.0/23`) |
| ex2-b2 | `i-0dad8716a8ff63dea` | 34.205.8.241 | B (`10.0.30.0/23`) |
| ex2-c1 | `i-051bd4379d35fe50a` | 54.160.12.207 | C (`10.0.33.0/28`) |
| ex2-c2 | `i-018eef38f38d25257` | 3.234.139.188 | C (`10.0.33.0/28`) |

Comprovació a la consola (captura real de les 6 instàncies creades per Terraform):

![Instàncies Terraform](assets/terraform_ec2.png)

Xarxa creada per Terraform: VPC `vpc-03b8289fcfd657e86` (`10.0.0.0/16`), IGW `igw-0eeae375352e59170`, taula de rutes `rtb-0b6adeae49d987d15` amb `0.0.0.0/0 → IGW` associada a les 3 subxarxes.

---

## 5. Neteja de recursos

```bash
terraform destroy -auto-approve
```

Elimina la VPC, les 3 subxarxes, l'IGW, la taula de rutes i les 6 instàncies. La VPC manual de la Part B s'elimina des de la consola un cop fetes les captures.

---

## 6. Conclusions

- S'ha comparat el mateix desplegament fet **manualment (consola)** i **automàticament (Terraform)**, amb captures reals d'ambdós.
- Les adreces IP coincideixen exactament amb l'enunciat i les 6 instàncies es reparteixen 2 per subxarxa a `us-east-1a`.
- El codi Terraform és modular i reutilitzable: canviant el mapa `subnets` o `instances_per_subnet` es regenera tota la topologia.
- S'ha respectat l'estructura de carpetes i s'han inclòs els diagrames draw.io i les captures de la consola AWS.
