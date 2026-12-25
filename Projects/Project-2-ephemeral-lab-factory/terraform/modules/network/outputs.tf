output "vpc_id" {
  value = aws_vpc.this.id
}

output "subnet_id" {
  value      = aws_subnet.public.id
  depends_on = [aws_route_table_association.public]
}

output "security_group_id" {
  value = aws_security_group.lab.id
}

output "app_port" {
  value = local.app_port
}
