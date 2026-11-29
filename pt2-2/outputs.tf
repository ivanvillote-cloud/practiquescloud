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
