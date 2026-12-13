# Pràctica 1.5 (RA1) - Infraestructura a AWS amb Terraform

Pràctica del mòdul **Cloud Computing** (ASIX2, INS Provençana). Es desplega a AWS una
infraestructura completa amb Terraform: VPC, subxarxes públiques i privades, Internet
Gateway, Security Group, instàncies EC2 i un bucket S3 opcional.

## Estructura del projecte

```
practiquescloud/
└── pt-1-5/
    ├── README.md        # Aquest fitxer
    ├── main.tf          # Recursos: VPC, subxarxes, IGW, rutes, SG, EC2 i S3
    ├── variables.tf     # Les 9 variables de l'exercici
    ├── outputs.tf       # IDs, IPs públiques/privades i nom del bucket
    └── provider.tf      # Proveïdor AWS (region = var.region)
```

## Requisits

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5
- Credencials d'AWS configurades al perfil per defecte (`aws configure`) o
  variables d'entorn `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` i `AWS_SESSION_TOKEN`

> No hi ha cap credencial dins del codi ni del repositori.

## Variables (`variables.tf`)

| Variable           | Tipus  | Valor per defecte | Descripció |
|--------------------|--------|-------------------|------------|
| `region`           | string | `us-east-1`       | Regió d'AWS |
| `project_name`     | string | `pt-1-5`          | Nom del projecte (prefix i tags) |
| `instance_count`   | number | `1`               | Instàncies per subxarxa |
| `subnet_count`     | number | `2`               | Subxarxes de cada tipus |
| `instance_type`    | string | `t3.micro`        | Tipus d'instància |
| `instance_ami`     | string | `""`              | AMI; buida = última Amazon Linux 2023 |
| `create_s3_bucket` | bool   | `true`            | Crea el bucket S3 o no |
| `vpc_cidr`         | string | `10.0.0.0/16`     | Xarxa de la VPC |
| `my_ip`            | string | `0.0.0.0/0`       | Xarxa permesa per SSH |

## Què es crea

1. **Xarxa**: 1 VPC `10.0.0.0/16`, 2 subxarxes públiques i 2 privades calculades amb
   `cidrsubnet` (sense solapaments), un Internet Gateway i una taula de rutes
   `0.0.0.0/0` associada a les subxarxes públiques.
2. **Security Group**: HTTP (80) obert a tothom, SSH (22) només des de `my_ip`,
   ICMP només des de dins de la VPC i egress total.
3. **EC2**: `subnet_count × instance_count` instàncies públiques (amb IP pública i
   Apache) i les mateixes privades (sense IP pública), repartides per subxarxes.
4. **S3**: bucket creat només si `create_s3_bucket = true` (`count = ... ? 1 : 0`).
5. **Tags** amb `project_name` a tots els recursos.

## Evidències del desplegament

A `assets/` hi ha el diagrama i les captures reals del desplegament fet a AWS Academy:

- `diagrama-infraestructura.svg` - diagrama de la infraestructura desplegada.
- `aws-ec2-instances.jpeg` - consola d'EC2 amb les 4 instàncies en execució.
- `aws-route-tables.jpeg` - taules de rutes (pública amb `0.0.0.0/0` cap a l'IGW).
- `aws-security-group.jpeg` - Security Group amb les regles.
- `aws-internet-gateway.jpeg` - Internet Gateway associat a la VPC.
- `http-instancia-publica.jpeg` - pàgina web servida per una instància pública.
- `terraform-outputs.txt` - outputs reals obtinguts de `terraform apply`.

## Passos per desplegar-ho

```bash
cd practiquescloud/pt-1-5

# 1. Configurar les credencials d'AWS (fora del repositori)
aws configure

# 2. Inicialitzar Terraform i baixar el proveïdor
terraform init

# 3. Validar i veure el pla
terraform validate
terraform plan

# 4. Crear la infraestructura
terraform apply
```

En acabar, Terraform mostra els outputs:

```
public_instance_ids        = [...]
public_instance_public_ips = [...]
private_instance_ids       = [...]
s3_bucket_name             = "pt-1-5-123456789012-bucket"
```

## Provar-ho

```bash
# HTTP a una instància pública (IP de l'output public_instance_public_ips)
curl http://<IP_PUBLICA>

# SSH només des de la IP definida a my_ip
ssh -i <clau.pem> ec2-user@<IP_PUBLICA>
```

## Destruir la infraestructura

Per no deixar costos oberts:

```bash
terraform destroy
```

## Notes

- En entorns sandbox com AWS Academy, la política SCP del compte pot bloquejar
  `s3:GetBucketObjectLockConfiguration` i fer fallar el bucket S3. En aquest cas es pot
  desplegar la resta de la infraestructura amb `terraform apply -var 'create_s3_bucket=false'`.
- Les subxarxes privades no tenen sortida a Internet (no hi ha NAT Gateway en aquesta pràctica).
- Si es canvia `create_s3_bucket` a `false`, l'output `s3_bucket_name` retorna `null`
  sense produir errors.
- El nom del bucket inclou l'ID del compte d'AWS perquè sigui únic a tot el món.
